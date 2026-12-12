#!/usr/bin/env python3
"""
Zero-Click Continuous App Store Release Automation for Live Apple Apps.

Reusable across any already-live iOS/macOS/tvOS/visionOS app on the Apple
Developer account (e.g. MacroPulse 6842953726, SiliconPulse, Pulse23).

Safety & Execution Pipeline:
  1. Environment hygiene (auto-sets ASC_BYPASS_KEYCHAIN=1; never prints secrets)
  2. Active Review Guard (exit 2 if any review is WAITING_FOR_REVIEW, IN_REVIEW,
     UNRESOLVED_ISSUES, or CANCELING)
  3. 72-Hour Anti-Abuse Cadence Guard (exit 3 if elapsed hours since the latest
     COMPLETE submission is below --min-hours)
  4. Live App Verification (exit 4 if no READY_FOR_DISTRIBUTION / READY_FOR_SALE
     version exists; auto-detects --copy-from if omitted)
  5. Target Version Creation / Reuse (reuses PREPARE_FOR_SUBMISSION; stops safely
     with exit 5 if target version is already live/in-review/non-editable)
  6. Bilingual What's New Sync from <metadata-dir>/<locale>/release_notes.txt
     (validates non-empty and <= 4000 chars per locale)
  7. Build Readiness Wait & Attach (polls asc builds list until processingState
     is VALID; aborts on INVALID/FAILED/expired/timeout)
  8. Hard `asc validate` Gate (exit 6 if any blocking issue or error exists)
  9. Zero-Click App Store Review Submission via `asc review submit --confirm`

Exit Codes:
  0  Success (dry-run verified or submission completed)
  1  CLI, API, metadata validation, build failure, or unexpected error
  2  Blocked by Active Review Guard
  3  Blocked by 72-Hour Anti-Abuse Cadence Guard
  4  Blocked by Live App Verification (app is not yet live)
  5  Blocked because target version already exists in a non-editable state
  6  Blocked by hard `asc validate` gate
"""

from __future__ import annotations

import argparse
import json
import os
import re
import shlex
import shutil
import subprocess
import sys
import time
from datetime import datetime, timedelta, timezone
from pathlib import Path
from typing import Any, Dict, List, Optional, Tuple

EXIT_OK = 0
EXIT_ERROR = 1
EXIT_ACTIVE_REVIEW = 2
EXIT_CADENCE_GUARD = 3
EXIT_NOT_LIVE = 4
EXIT_VERSION_CONFLICT = 5
EXIT_VALIDATION_FAILED = 6

ACTIVE_SUBMISSION_STATES = frozenset(
    {
        "WAITING_FOR_REVIEW",
        "IN_REVIEW",
        "UNRESOLVED_ISSUES",
        "CANCELING",
    }
)

ACTIVE_VERSION_REVIEW_STATES = frozenset(
    {
        "WAITING_FOR_REVIEW",
        "IN_REVIEW",
        "PENDING_APPLE_RELEASE",
        "PROCESSING_FOR_APP_STORE",
    }
)

EDITABLE_REUSE_STATES = frozenset({"PREPARE_FOR_SUBMISSION"})

MAX_WHATS_NEW_CHARS = 4000

_PRIVATE_KEY_RE = re.compile(
    r"-----BEGIN [A-Z0-9 ]*PRIVATE KEY-----.*?-----END [A-Z0-9 ]*PRIVATE KEY-----",
    re.DOTALL,
)


class ReleaseError(Exception):
    """Structured pipeline failure with explicit exit code and optional details."""

    def __init__(
        self,
        message: str,
        *,
        exit_code: int = EXIT_ERROR,
        status: str = "ERROR",
        details: Optional[Dict[str, Any]] = None,
    ) -> None:
        super().__init__(message)
        self.message = message
        self.exit_code = exit_code
        self.status = status
        self.details = details or {}


def log(msg: str) -> None:
    """Emit human-readable progress diagnostics strictly to stderr."""
    sys.stderr.write(f"[auto_release_asc] {msg}\n")
    sys.stderr.flush()


def redact_secrets(text: str) -> str:
    """Scrub any accidental private key blocks before printing diagnostics."""
    return _PRIVATE_KEY_RE.sub("[REDACTED_PRIVATE_KEY]", text)


def parse_iso8601(value: str) -> datetime:
    """Parse RFC3339 / ISO-8601 timestamps into timezone-aware UTC datetimes."""
    cleaned = value.strip()
    if cleaned.endswith("Z"):
        cleaned = cleaned[:-1] + "+00:00"
    dt = datetime.fromisoformat(cleaned)
    if dt.tzinfo is None:
        dt = dt.replace(tzinfo=timezone.utc)
    return dt.astimezone(timezone.utc)


def fmt_utc(dt: datetime) -> str:
    """Format a datetime as canonical UTC RFC3339."""
    return dt.astimezone(timezone.utc).strftime("%Y-%m-%dT%H:%M:%SZ")


def build_asc_env() -> Dict[str, str]:
    """Prepare clean subprocess environment with ASC_BYPASS_KEYCHAIN=1."""
    env = dict(os.environ)
    if not env.get("ASC_BYPASS_KEYCHAIN"):
        env["ASC_BYPASS_KEYCHAIN"] = "1"
    local_bin = str(Path.home() / ".local" / "bin")
    current_path = env.get("PATH", "")
    path_parts = current_path.split(os.pathsep) if current_path else []
    if local_bin not in path_parts and Path(local_bin).is_dir():
        env["PATH"] = (
            f"{local_bin}{os.pathsep}{current_path}" if current_path else local_bin
        )
    return env


def resolve_asc_binary(env: Dict[str, str]) -> str:
    """Locate the installed `asc` CLI binary."""
    binary = shutil.which("asc", path=env.get("PATH"))
    if not binary:
        raise ReleaseError(
            "Unable to locate 'asc' CLI on PATH (checked PATH and ~/.local/bin).",
            exit_code=EXIT_ERROR,
            status="MISSING_ASC_CLI",
        )
    return binary


def format_cmd(args: List[str]) -> str:
    """Format an asc CLI invocation cleanly for dry-run plans and receipts."""
    return shlex.join(["asc", *args])


def parse_json_output(raw: str) -> Any:
    """Parse JSON from stdout, tolerating leading/trailing whitespace."""
    stripped = raw.strip()
    if not stripped:
        return None
    try:
        return json.loads(stripped)
    except json.JSONDecodeError:
        # Handle rare case where non-JSON lines precede a JSON payload
        for idx, ch in enumerate(stripped):
            if ch in "{[":
                try:
                    return json.loads(stripped[idx:])
                except json.JSONDecodeError:
                    continue
        return None


def run_asc(
    asc_bin: str,
    env: Dict[str, str],
    args: List[str],
    *,
    allow_nonzero: bool = False,
) -> Tuple[int, Any, str, str]:
    """Execute an asc CLI command, keeping stdout JSON separate from stderr."""
    proc = subprocess.run(
        [asc_bin, *args],
        env=env,
        capture_output=True,
        text=True,
        check=False,
    )
    payload = parse_json_output(proc.stdout)
    if proc.returncode != 0 and not allow_nonzero:
        err_detail = redact_secrets((proc.stderr or proc.stdout).strip())
        if len(err_detail) > 1200:
            err_detail = err_detail[:1200] + "... [truncated]"
        raise ReleaseError(
            f"asc command failed (exit {proc.returncode}): {format_cmd(args)}\n{err_detail}",
            exit_code=EXIT_ERROR,
            status="ASC_COMMAND_FAILED",
            details={
                "command": format_cmd(args),
                "returncode": proc.returncode,
                "stderr": err_detail,
            },
        )
    return proc.returncode, payload, proc.stdout, proc.stderr


def get_version_state(version_obj: Dict[str, Any]) -> str:
    """Return canonical version state preferring appVersionState over appStoreState."""
    attrs = version_obj.get("attributes") or {}
    state = attrs.get("appVersionState") or attrs.get("appStoreState") or ""
    return str(state).upper()


def is_live_version(version_obj: Dict[str, Any]) -> bool:
    """
    Determine whether an appStoreVersion represents the currently live release.

    Follows App Store Connect semantics:
      - If appVersionState is present, READY_FOR_DISTRIBUTION is authoritative.
      - Otherwise fall back to deprecated appStoreState == READY_FOR_SALE.
    """
    attrs = version_obj.get("attributes") or {}
    app_version_state = attrs.get("appVersionState")
    app_store_state = attrs.get("appStoreState")
    if app_version_state:
        return str(app_version_state).upper() == "READY_FOR_DISTRIBUTION"
    return str(app_store_state or "").upper() == "READY_FOR_SALE"


def version_created_dt(version_obj: Dict[str, Any]) -> datetime:
    """Return parsed createdDate or UTC epoch for deterministic sorting."""
    created = (version_obj.get("attributes") or {}).get("createdDate")
    if not created:
        return datetime(1970, 1, 1, tzinfo=timezone.utc)
    try:
        return parse_iso8601(str(created))
    except ValueError:
        return datetime(1970, 1, 1, tzinfo=timezone.utc)


def extract_version_id(payload: Any) -> Optional[str]:
    """Defensively extract a version ID from `asc versions create` JSON output."""
    if not isinstance(payload, dict):
        return None
    if isinstance(payload.get("data"), dict) and payload["data"].get("id"):
        return str(payload["data"]["id"])
    for key in ("versionId", "id"):
        if payload.get(key):
            return str(payload[key])
    return None


def extract_submission_id(payload: Any) -> Optional[str]:
    """Defensively extract a submission ID from `asc review submit` JSON output."""
    if not isinstance(payload, dict):
        return None
    for key in ("submissionId", "reviewSubmissionId", "id"):
        if payload.get(key):
            return str(payload[key])
    for nested_key in ("submission", "reviewSubmission", "data"):
        nested = payload.get(nested_key)
        if isinstance(nested, dict) and nested.get("id"):
            return str(nested["id"])
    return None


def load_release_notes(metadata_dir: Path, locale: str) -> Tuple[Path, str]:
    """Load and validate <metadata-dir>/<locale>/release_notes.txt."""
    notes_path = metadata_dir / locale / "release_notes.txt"
    if not notes_path.is_file():
        raise ReleaseError(
            f"Missing required release notes file for locale '{locale}': {notes_path}",
            exit_code=EXIT_ERROR,
            status="MISSING_RELEASE_NOTES",
            details={"locale": locale, "path": str(notes_path)},
        )
    text = notes_path.read_text(encoding="utf-8").strip()
    if not text:
        raise ReleaseError(
            f"Release notes file for locale '{locale}' is empty: {notes_path}",
            exit_code=EXIT_ERROR,
            status="EMPTY_RELEASE_NOTES",
            details={"locale": locale, "path": str(notes_path)},
        )
    if len(text) > MAX_WHATS_NEW_CHARS:
        raise ReleaseError(
            f"Release notes for locale '{locale}' exceed Apple's {MAX_WHATS_NEW_CHARS}-char limit "
            f"({len(text)} chars): {notes_path}",
            exit_code=EXIT_ERROR,
            status="RELEASE_NOTES_TOO_LONG",
            details={
                "locale": locale,
                "path": str(notes_path),
                "length": len(text),
                "limit": MAX_WHATS_NEW_CHARS,
            },
        )
    return notes_path, text


MAX_DESCRIPTION_CHARS = 4000


def load_optional_description(metadata_dir: Path, locale: str) -> Optional[Tuple[Path, str]]:
    """Load and validate optional <metadata-dir>/<locale>/description.txt (<= 4000 chars)."""
    desc_path = metadata_dir / locale / "description.txt"
    if not desc_path.is_file():
        return None
    text = desc_path.read_text(encoding="utf-8").strip()
    if not text:
        return None
    if len(text) > MAX_DESCRIPTION_CHARS:
        raise ReleaseError(
            f"Description for locale '{locale}' exceeds Apple's {MAX_DESCRIPTION_CHARS}-char limit "
            f"({len(text)} chars): {desc_path}",
            exit_code=EXIT_ERROR,
            status="DESCRIPTION_TOO_LONG",
            details={
                "locale": locale,
                "path": str(desc_path),
                "length": len(text),
                "limit": MAX_DESCRIPTION_CHARS,
            },
        )
    return desc_path, text


def find_target_build(
    asc_bin: str,
    env: Dict[str, str],
    *,
    app_id: str,
    build_number: str,
    target_version: str,
    platform: str,
) -> Optional[Dict[str, Any]]:
    """
    Find a build matching --build-number via `asc builds list --limit 20`.
    Falls back to `--build-number` filter if the build is not in the top 20.
    """
    def _extract_match(payload: Any) -> Optional[Dict[str, Any]]:
        if not isinstance(payload, dict):
            return None
        builds = payload.get("data") or []
        included = payload.get("included") or []
        prerelease_map: Dict[str, Dict[str, Any]] = {}
        for item in included:
            if item.get("type") == "preReleaseVersions" and item.get("id"):
                prerelease_map[str(item["id"])] = item.get("attributes") or {}

        candidates: List[Tuple[int, Dict[str, Any]]] = []
        for b in builds:
            attrs = b.get("attributes") or {}
            if str(attrs.get("version") or "") != str(build_number):
                continue
            rel_pr = (
                (b.get("relationships") or {})
                .get("preReleaseVersion", {})
                .get("data")
            )
            pr_attrs: Dict[str, Any] = {}
            if isinstance(rel_pr, dict) and rel_pr.get("id"):
                pr_attrs = prerelease_map.get(str(rel_pr["id"]), {})

            pr_version = pr_attrs.get("version")
            pr_platform = pr_attrs.get("platform")
            if pr_platform and str(pr_platform).upper() != platform.upper():
                continue

            # Prefer exact match on marketing version + non-expired
            score = 0
            if pr_version and str(pr_version) == str(target_version):
                score += 10
            elif pr_version and str(pr_version) != str(target_version):
                # Marketing version mismatch: keep score negative so we detect it cleanly
                score -= 5
            if not attrs.get("expired", False):
                score += 2
            if str(attrs.get("processingState") or "").upper() == "VALID":
                score += 1

            enriched = dict(b)
            enriched["_preReleaseVersion"] = pr_version
            enriched["_preReleasePlatform"] = pr_platform
            candidates.append((score, enriched))

        if not candidates:
            return None
        candidates.sort(key=lambda pair: pair[0], reverse=True)
        return candidates[0][1]

    _, payload, _, _ = run_asc(
        asc_bin,
        env,
        [
            "builds",
            "list",
            "--app",
            app_id,
            "--limit",
            "20",
            "--sort",
            "-uploadedDate",
            "--include",
            "preReleaseVersion",
            "--output",
            "json",
        ],
    )
    match = _extract_match(payload)
    if match is not None:
        return match

    # Fallback targeted lookup if app has >20 builds
    _, fallback_payload, _, _ = run_asc(
        asc_bin,
        env,
        [
            "builds",
            "list",
            "--app",
            app_id,
            "--build-number",
            str(build_number),
            "--include",
            "preReleaseVersion",
            "--output",
            "json",
        ],
    )
    return _extract_match(fallback_payload)


def parse_validation_report(payload: Any) -> Tuple[int, int, int, int, List[Dict[str, Any]]]:
    """Extract (blocking, errors, warnings, infos, blocking_items) from `asc validate` JSON."""
    if not isinstance(payload, dict):
        return (1, 1, 0, 0, [{"message": "Invalid or empty JSON from asc validate"}])
    summary = payload.get("summary") or {}
    blocking = int(summary.get("blocking", 0))
    errors = int(summary.get("errors", 0))
    warnings = int(summary.get("warnings", 0))
    infos = int(summary.get("infos", 0))

    blocking_items: List[Dict[str, Any]] = []
    remediation = payload.get("remediation") or {}
    for step in remediation.get("steps") or []:
        if step.get("blocking") or str(step.get("severity", "")).lower() == "error":
            blocking_items.append(
                {
                    "checkId": step.get("checkId"),
                    "severity": step.get("severity"),
                    "message": step.get("message"),
                    "remediation": step.get("remediation"),
                }
            )
    if not blocking_items:
        for chk in payload.get("checks") or []:
            if str(chk.get("severity", "")).lower() == "error":
                blocking_items.append(
                    {
                        "checkId": chk.get("id"),
                        "severity": chk.get("severity"),
                        "message": chk.get("message"),
                        "remediation": chk.get("remediation"),
                    }
                )
    return blocking, errors, warnings, infos, blocking_items


def print_human_receipt(receipt: Dict[str, Any]) -> None:
    """Print a concise human-readable receipt summary to stderr."""
    lines = [
        "",
        "=" * 72,
        f"ZERO-CLICK APP STORE RELEASE RECEIPT ({receipt.get('mode', '').upper()})",
        "=" * 72,
        f"Status                   : {receipt.get('status')}",
        f"App ID / Platform        : {receipt.get('appId')} ({receipt.get('platform')})",
        f"Target Version           : {receipt.get('version')} (versionId={receipt.get('versionId') or 'TBD_ON_CONFIRM'})",
        f"Copy Metadata From       : {receipt.get('copyFromVersion')}",
        f"Target Build             : #{receipt.get('buildNumber')} (buildId={receipt.get('buildId') or 'TBD'}, state={receipt.get('buildState')})",
        f"Submission ID            : {receipt.get('submissionId') or 'N/A (dry-run)'}",
        f"Active Review Guard      : {receipt.get('activeReviewGuard')}",
        f"Cadence Guard (>={receipt.get('minHoursGuard')}h)  : {receipt.get('cadenceGuard')}",
        f"Elapsed Since Prior      : {receipt.get('elapsedHoursSincePrior')}h (prior={receipt.get('priorSubmissionDateUTC')})",
        f"Next Eligible Window UTC : {receipt.get('nextEligibleWindowUTC')}",
        f"Live App Guard           : {receipt.get('liveAppGuard')} (live={receipt.get('liveVersion')})",
    ]
    whats_new = receipt.get("whatsNewLocales") or {}
    if whats_new:
        summary_parts = [f"{loc} ({info['chars']} chars)" for loc, info in whats_new.items()]
        lines.append(f"What's New Synced/Ready  : {', '.join(summary_parts)}")
    if receipt.get("validationSummary"):
        vs = receipt["validationSummary"]
        lines.append(
            f"asc validate Summary     : blocking={vs.get('blocking')} errors={vs.get('errors')} "
            f"warnings={vs.get('warnings')} infos={vs.get('infos')}"
        )
    cmds = receipt.get("plannedCommands") or receipt.get("executedCommands") or []
    if cmds:
        label = "Planned Commands" if receipt.get("mode") == "dry_run" else "Executed Commands"
        lines.append(f"\n{label}:")
        for idx, cmd in enumerate(cmds, 1):
            lines.append(f"  {idx}. {cmd}")
    lines.append("=" * 72)
    sys.stderr.write("\n".join(lines) + "\n")
    sys.stderr.flush()


def build_arg_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description=(
            "Zero-click continuous App Store release automation for already-live "
            "Apple apps with Active Review Guard, 72h anti-abuse cadence guard, "
            "bilingual What's New sync, and hard `asc validate` gating."
        )
    )
    parser.add_argument(
        "--app-id",
        required=True,
        help="App Store Connect App ID (e.g. 6842953726)",
    )
    parser.add_argument(
        "--version",
        required=True,
        help="Target App Store marketing version string (e.g. 1.01)",
    )
    parser.add_argument(
        "--build-number",
        required=True,
        help="Target CFBundleVersion build number (e.g. 16)",
    )
    parser.add_argument(
        "--metadata-dir",
        default="metadata",
        help="Metadata directory containing <locale>/release_notes.txt (default: metadata)",
    )
    parser.add_argument(
        "--copy-from",
        default=None,
        help="Previous live version string to copy metadata from (auto-detected if omitted)",
    )
    parser.add_argument(
        "--min-hours",
        type=float,
        default=72.0,
        help="Minimum hours required since last COMPLETE review submission (default: 72.0)",
    )
    parser.add_argument(
        "--platform",
        default="IOS",
        choices=["IOS", "MAC_OS", "TV_OS", "VISION_OS"],
        help="App Store Connect platform (default: IOS)",
    )
    parser.add_argument(
        "--release-type",
        default="AFTER_APPROVAL",
        choices=["AFTER_APPROVAL", "MANUAL", "SCHEDULED"],
        help="App Store release type for newly created version (default: AFTER_APPROVAL)",
    )
    parser.add_argument(
        "--wait-build-seconds",
        type=int,
        default=900,
        help="Max seconds to poll asc builds list until target build is VALID (default: 900)",
    )
    parser.add_argument(
        "--poll-interval",
        type=int,
        default=15,
        help="Seconds between build-processing polls in --confirm mode (default: 15)",
    )

    mode_group = parser.add_mutually_exclusive_group(required=True)
    mode_group.add_argument(
        "--dry-run",
        action="store_true",
        help="Audit all guards, validate release notes, and print planned commands & JSON without mutating ASC",
    )
    mode_group.add_argument(
        "--confirm",
        action="store_true",
        help="Execute App Store Connect mutations and submit for Apple Review",
    )
    return parser


def run_pipeline(args: argparse.Namespace) -> Dict[str, Any]:
    now_utc = datetime.now(timezone.utc)
    mode = "dry_run" if args.dry_run else "confirm"
    metadata_dir = Path(args.metadata_dir)

    # Stage 1: Environment Hygiene
    env = build_asc_env()
    asc_bin = resolve_asc_binary(env)
    log(
        f"Stage 1/9 [Env Hygiene]: ASC_BYPASS_KEYCHAIN={env['ASC_BYPASS_KEYCHAIN']}, "
        f"mode={mode}, app={args.app_id}, target={args.version} (build #{args.build_number}), "
        f"platform={args.platform}"
    )

    # Stage 2: Active Review Guard
    log("Stage 2/9 [Active Review Guard]: Querying review submissions & versions...")
    _, sub_payload, _, _ = run_asc(
        asc_bin,
        env,
        [
            "review",
            "submissions-list",
            "--app",
            args.app_id,
            "--paginate",
            "--output",
            "json",
        ],
    )
    _, ver_payload, _, _ = run_asc(
        asc_bin,
        env,
        [
            "versions",
            "list",
            "--app",
            args.app_id,
            "--platform",
            args.platform,
            "--include",
            "build",
            "--paginate",
            "--output",
            "json",
        ],
    )

    all_submissions: List[Dict[str, Any]] = (
        sub_payload.get("data", []) if isinstance(sub_payload, dict) else []
    )
    platform_submissions = [
        s
        for s in all_submissions
        if not (s.get("attributes") or {}).get("platform")
        or str((s.get("attributes") or {}).get("platform")).upper() == args.platform.upper()
    ]
    versions: List[Dict[str, Any]] = (
        ver_payload.get("data", []) if isinstance(ver_payload, dict) else []
    )

    blocking_subs = [
        {
            "id": s.get("id"),
            "state": (s.get("attributes") or {}).get("state"),
            "platform": (s.get("attributes") or {}).get("platform"),
            "submittedDate": (s.get("attributes") or {}).get("submittedDate"),
        }
        for s in platform_submissions
        if str((s.get("attributes") or {}).get("state") or "").upper()
        in ACTIVE_SUBMISSION_STATES
    ]
    blocking_vers = [
        {
            "id": v.get("id"),
            "versionString": (v.get("attributes") or {}).get("versionString"),
            "state": get_version_state(v),
        }
        for v in versions
        if get_version_state(v) in ACTIVE_VERSION_REVIEW_STATES
    ]

    if blocking_subs or blocking_vers:
        raise ReleaseError(
            "Active Apple review in flight — refusing to cancel or disturb an active submission.",
            exit_code=EXIT_ACTIVE_REVIEW,
            status="BLOCKED_ACTIVE_REVIEW",
            details={
                "appId": args.app_id,
                "platform": args.platform,
                "activeReviewGuard": "BLOCKED",
                "blockingSubmissions": blocking_subs,
                "blockingVersions": blocking_vers,
            },
        )
    log(
        f"Stage 2/9 [Active Review Guard]: PASSED "
        f"({len(platform_submissions)} historical submission(s), 0 active)."
    )

    # Stage 3: 72-Hour Anti-Abuse Cadence Guard
    complete_submissions: List[Tuple[datetime, Dict[str, Any]]] = []
    for s in platform_submissions:
        attrs = s.get("attributes") or {}
        if str(attrs.get("state") or "").upper() == "COMPLETE" and attrs.get("submittedDate"):
            try:
                dt = parse_iso8601(str(attrs["submittedDate"]))
                complete_submissions.append((dt, s))
            except ValueError:
                continue

    elapsed_hours: Optional[float] = None
    prior_submission_utc: Optional[str] = None
    prior_submission_id: Optional[str] = None
    if complete_submissions:
        complete_submissions.sort(key=lambda pair: pair[0], reverse=True)
        latest_dt, latest_sub = complete_submissions[0]
        prior_submission_utc = fmt_utc(latest_dt)
        prior_submission_id = str(latest_sub.get("id") or "")
        elapsed_hours = (now_utc - latest_dt).total_seconds() / 3600.0
        window_opens_dt = latest_dt + timedelta(hours=args.min_hours)

        if elapsed_hours < args.min_hours:
            remaining_hours = args.min_hours - elapsed_hours
            raise ReleaseError(
                f"{args.min_hours:g}h anti-abuse cadence guard active: only {elapsed_hours:.2f}h "
                f"elapsed since prior COMPLETE submission ({prior_submission_utc}); wait "
                f"{remaining_hours:.2f}h more until {fmt_utc(window_opens_dt)}.",
                exit_code=EXIT_CADENCE_GUARD,
                status="BLOCKED_CADENCE_GUARD",
                details={
                    "appId": args.app_id,
                    "platform": args.platform,
                    "activeReviewGuard": "PASSED",
                    "cadenceGuard": "BLOCKED",
                    "minHoursGuard": args.min_hours,
                    "priorSubmissionId": prior_submission_id,
                    "priorSubmissionDateUTC": prior_submission_utc,
                    "elapsedHoursSincePrior": round(elapsed_hours, 2),
                    "remainingHours": round(remaining_hours, 2),
                    "nextEligibleWindowUTC": fmt_utc(window_opens_dt),
                },
            )
        log(
            f"Stage 3/9 [Cadence Guard]: PASSED ({elapsed_hours:.2f}h elapsed >= "
            f"{args.min_hours:.1f}h since {prior_submission_utc})."
        )
    else:
        log(
            "Stage 3/9 [Cadence Guard]: PASSED (no prior COMPLETE reviewSubmissions "
            "records returned by API)."
        )

    # Stage 4: Live App Verification
    live_versions = [v for v in versions if is_live_version(v)]
    live_versions.sort(key=version_created_dt, reverse=True)
    if not live_versions:
        raise ReleaseError(
            f"No READY_FOR_DISTRIBUTION / READY_FOR_SALE version found for app {args.app_id} "
            f"({args.platform}). This script only automates updates for already-live apps "
            f"(whose App Privacy is already published).",
            exit_code=EXIT_NOT_LIVE,
            status="BLOCKED_NOT_LIVE",
            details={
                "appId": args.app_id,
                "platform": args.platform,
                "activeReviewGuard": "PASSED",
                "cadenceGuard": "PASSED",
                "liveAppGuard": "BLOCKED",
                "versionsFound": [
                    {
                        "id": v.get("id"),
                        "versionString": (v.get("attributes") or {}).get("versionString"),
                        "state": get_version_state(v),
                    }
                    for v in versions
                ],
            },
        )

    live_version = live_versions[0]
    live_version_str = str((live_version.get("attributes") or {}).get("versionString"))
    live_version_id = str(live_version.get("id"))

    if args.copy_from:
        copy_matches = [
            v
            for v in versions
            if str((v.get("attributes") or {}).get("versionString")) == str(args.copy_from)
        ]
        if not copy_matches:
            available = [
                str((v.get("attributes") or {}).get("versionString")) for v in versions
            ]
            raise ReleaseError(
                f"--copy-from version '{args.copy_from}' was not found on app {args.app_id} "
                f"({args.platform}). Available versions: {available}",
                exit_code=EXIT_ERROR,
                status="COPY_FROM_NOT_FOUND",
            )
        copy_from_str = str(args.copy_from)
        copy_from_version_id = str(copy_matches[0].get("id"))
    else:
        copy_from_str = live_version_str
        copy_from_version_id = live_version_id

    log(
        f"Stage 4/9 [Live App Verification]: PASSED (live={live_version_str}, "
        f"copy_from={copy_from_str})."
    )

    # Stage 5: Target Version Creation / Reuse
    planned_commands: List[str] = []
    executed_commands: List[str] = []

    target_matches = [
        v
        for v in versions
        if str((v.get("attributes") or {}).get("versionString")) == str(args.version)
    ]

    version_id: Optional[str] = None
    existing_attached_build_id: Optional[str] = None
    version_action: str

    if target_matches:
        existing_ver = target_matches[0]
        existing_state = get_version_state(existing_ver)
        existing_id = str(existing_ver.get("id"))
        if existing_state in EDITABLE_REUSE_STATES:
            version_id = existing_id
            version_action = "reused_existing"
            rel_build = (
                (existing_ver.get("relationships") or {})
                .get("build", {})
                .get("data")
            )
            if isinstance(rel_build, dict) and rel_build.get("id"):
                existing_attached_build_id = str(rel_build["id"])
            log(
                f"Stage 5/9 [Target Version]: Reusing existing PREPARE_FOR_SUBMISSION "
                f"version {args.version} (id={version_id})."
            )
        else:
            raise ReleaseError(
                f"Target version '{args.version}' already exists in non-editable state "
                f"'{existing_state}' (id={existing_id}). Bump MARKETING_VERSION before releasing.",
                exit_code=EXIT_VERSION_CONFLICT,
                status="BLOCKED_TARGET_VERSION_STATE",
                details={
                    "appId": args.app_id,
                    "platform": args.platform,
                    "version": args.version,
                    "existingVersionId": existing_id,
                    "existingVersionState": existing_state,
                    "activeReviewGuard": "PASSED",
                    "cadenceGuard": "PASSED",
                    "liveAppGuard": "PASSED",
                    "elapsedHoursSincePrior": (
                        round(elapsed_hours, 2) if elapsed_hours is not None else None
                    ),
                },
            )
    else:
        create_args = [
            "versions",
            "create",
            "--app",
            args.app_id,
            "--version",
            args.version,
            "--platform",
            args.platform,
            "--copy-metadata-from",
            copy_from_str,
            "--release-type",
            args.release_type,
            "--output",
            "json",
        ]
        if args.dry_run:
            version_action = "plan_create"
            planned_commands.append(format_cmd(create_args))
            log(
                f"Stage 5/9 [Target Version]: DRY-RUN planned creation of {args.version} "
                f"(copy-metadata-from={copy_from_str}, release-type={args.release_type})."
            )
        else:
            log(
                f"Stage 5/9 [Target Version]: Creating version {args.version} "
                f"(copy-metadata-from={copy_from_str})..."
            )
            _, created_payload, _, _ = run_asc(asc_bin, env, create_args)
            executed_commands.append(format_cmd(create_args))
            version_id = extract_version_id(created_payload)
            if not version_id:
                _, refreshed_payload, _, _ = run_asc(
                    asc_bin,
                    env,
                    [
                        "versions",
                        "list",
                        "--app",
                        args.app_id,
                        "--version",
                        args.version,
                        "--platform",
                        args.platform,
                        "--output",
                        "json",
                    ],
                )
                refreshed = (
                    refreshed_payload.get("data", [])
                    if isinstance(refreshed_payload, dict)
                    else []
                )
                if refreshed and refreshed[0].get("id"):
                    version_id = str(refreshed[0]["id"])
            if not version_id:
                raise ReleaseError(
                    f"Version {args.version} creation succeeded but version ID could not be resolved.",
                    exit_code=EXIT_ERROR,
                    status="VERSION_ID_UNRESOLVED",
                )
            version_action = "created"
            log(f"Stage 5/9 [Target Version]: Created version {args.version} (id={version_id}).")

    # Stage 6: Bilingual What's New Sync
    loc_source_version_id = version_id if version_id else copy_from_version_id
    log(
        f"Stage 6/9 [What's New Sync]: Reading version localizations from "
        f"versionId={loc_source_version_id}..."
    )
    _, loc_payload, _, _ = run_asc(
        asc_bin,
        env,
        [
            "localizations",
            "list",
            "--version",
            loc_source_version_id,
            "--paginate",
            "--output",
            "json",
        ],
    )
    localizations: List[Dict[str, Any]] = (
        loc_payload.get("data", []) if isinstance(loc_payload, dict) else []
    )
    if not localizations:
        raise ReleaseError(
            f"No version localizations found for versionId={loc_source_version_id}.",
            exit_code=EXIT_ERROR,
            status="NO_LOCALIZATIONS_FOUND",
        )
    localizations.sort(key=lambda item: str((item.get("attributes") or {}).get("locale") or ""))

    whats_new_summary: Dict[str, Dict[str, Any]] = {}
    prepared_updates: List[Tuple[str, str, Path, str, Optional[Tuple[Path, str]]]] = []
    # Validate ALL locales first so we never perform partial metadata writes
    for loc in localizations:
        locale = str((loc.get("attributes") or {}).get("locale") or "")
        if not locale:
            continue
        notes_path, notes_text = load_release_notes(metadata_dir, locale)
        desc_entry = load_optional_description(metadata_dir, locale)
        target_loc_id = str(loc.get("id")) if version_id else f"<NEW_VERSION_LOC_ID:{locale}>"
        prepared_updates.append((locale, target_loc_id, notes_path, notes_text, desc_entry))

    for locale, target_loc_id, notes_path, notes_text, desc_entry in prepared_updates:
        update_args = [
            "localizations",
            "update",
            "--id",
            target_loc_id,
            "--whats-new",
            notes_text,
        ]
        if desc_entry is not None:
            update_args.extend(["--description", desc_entry[1]])
        update_args.extend(["--output", "json"])

        loc_info: Dict[str, Any] = {
            "localizationId": target_loc_id,
            "sourceFile": str(notes_path),
            "chars": len(notes_text),
            "limit": MAX_WHATS_NEW_CHARS,
            "synced": not args.dry_run,
        }
        if desc_entry is not None:
            loc_info["descriptionFile"] = str(desc_entry[0])
            loc_info["descriptionChars"] = len(desc_entry[1])
            loc_info["descriptionLimit"] = MAX_DESCRIPTION_CHARS
        whats_new_summary[locale] = loc_info

        desc_note = (
            f" + description ({len(desc_entry[1])}/{MAX_DESCRIPTION_CHARS} chars from {desc_entry[0]})"
            if desc_entry is not None
            else ""
        )
        if args.dry_run:
            planned_commands.append(format_cmd(update_args))
            log(
                f"Stage 6/9 [What's New Sync]: DRY-RUN validated {locale} "
                f"({len(notes_text)}/{MAX_WHATS_NEW_CHARS} chars from {notes_path}){desc_note}."
            )
        else:
            run_asc(asc_bin, env, update_args)
            executed_commands.append(format_cmd(update_args))
            log(
                f"Stage 6/9 [What's New Sync]: Updated {locale} "
                f"({len(notes_text)} chars, locId={target_loc_id}){desc_note}."
            )

    # Stage 7: Build Readiness Wait & Attach
    log(
        f"Stage 7/9 [Build Wait & Attach]: Inspecting build #{args.build_number} "
        f"(version {args.version})..."
    )
    build_id: Optional[str] = None
    build_state: str = "NOT_YET_UPLOADED"
    build_marketing_version: Optional[str] = None

    if args.dry_run:
        matched_build = find_target_build(
            asc_bin,
            env,
            app_id=args.app_id,
            build_number=args.build_number,
            target_version=args.version,
            platform=args.platform,
        )
        if matched_build:
            attrs = matched_build.get("attributes") or {}
            cand_id = str(matched_build.get("id"))
            cand_state = str(attrs.get("processingState") or "UNKNOWN").upper()
            cand_marketing_version = matched_build.get("_preReleaseVersion")
            if cand_marketing_version and str(cand_marketing_version) != str(args.version):
                log(
                    f"Stage 7/9 [Build Wait & Attach]: DRY-RUN ignoring existing build "
                    f"#{args.build_number} (id={cand_id}) because it belongs to marketing version "
                    f"{cand_marketing_version}, not target {args.version}."
                )
            else:
                build_id = cand_id
                build_state = cand_state
                build_marketing_version = cand_marketing_version
                if attrs.get("expired"):
                    raise ReleaseError(
                        f"Build #{args.build_number} (id={build_id}) is expired.",
                        exit_code=EXIT_ERROR,
                        status="BUILD_EXPIRED",
                    )
                if build_state in {"INVALID", "FAILED"}:
                    raise ReleaseError(
                        f"Build #{args.build_number} (id={build_id}) has terminal state {build_state}.",
                        exit_code=EXIT_ERROR,
                        status="BUILD_INVALID",
                    )
                log(
                    f"Stage 7/9 [Build Wait & Attach]: DRY-RUN found build #{args.build_number} "
                    f"(id={build_id}, state={build_state})."
                )
        else:
            log(
                f"Stage 7/9 [Build Wait & Attach]: DRY-RUN build #{args.build_number} not yet "
                f"uploaded (will poll up to {args.wait_build_seconds}s in --confirm mode)."
            )

        attach_args = [
            "versions",
            "attach-build",
            "--version-id",
            version_id or "<NEW_VERSION_ID>",
            "--build-id",
            build_id or f"<BUILD_ID_FOR_{args.build_number}>",
            "--output",
            "json",
        ]
        planned_commands.append(format_cmd(attach_args))
    else:
        deadline = time.monotonic() + max(0, args.wait_build_seconds)
        poll_interval = max(5, args.poll_interval)
        attempt = 0
        while True:
            attempt += 1
            matched_build = find_target_build(
                asc_bin,
                env,
                app_id=args.app_id,
                build_number=args.build_number,
                target_version=args.version,
                platform=args.platform,
            )
            if matched_build:
                attrs = matched_build.get("attributes") or {}
                candidate_id = str(matched_build.get("id"))
                candidate_state = str(attrs.get("processingState") or "UNKNOWN").upper()
                candidate_ver = matched_build.get("_preReleaseVersion")

                if candidate_ver and str(candidate_ver) != str(args.version):
                    log(
                        f"Stage 7/9 [Build Wait & Attach]: Poll #{attempt}: found build "
                        f"#{args.build_number} for version {candidate_ver}, waiting for "
                        f"version {args.version}..."
                    )
                elif attrs.get("expired"):
                    raise ReleaseError(
                        f"Build #{args.build_number} (id={candidate_id}) is expired.",
                        exit_code=EXIT_ERROR,
                        status="BUILD_EXPIRED",
                    )
                elif candidate_state == "VALID":
                    build_id = candidate_id
                    build_state = "VALID"
                    build_marketing_version = candidate_ver
                    log(
                        f"Stage 7/9 [Build Wait & Attach]: Build #{args.build_number} is VALID "
                        f"(id={build_id})."
                    )
                    break
                elif candidate_state in {"INVALID", "FAILED"}:
                    raise ReleaseError(
                        f"Build #{args.build_number} (id={candidate_id}) failed Apple processing "
                        f"(state={candidate_state}).",
                        exit_code=EXIT_ERROR,
                        status="BUILD_INVALID",
                    )
                else:
                    remaining_s = int(max(0, deadline - time.monotonic()))
                    log(
                        f"Stage 7/9 [Build Wait & Attach]: Poll #{attempt}: build "
                        f"#{args.build_number} state={candidate_state} "
                        f"({remaining_s}s remaining)..."
                    )
            else:
                remaining_s = int(max(0, deadline - time.monotonic()))
                log(
                    f"Stage 7/9 [Build Wait & Attach]: Poll #{attempt}: build "
                    f"#{args.build_number} not yet visible in ASC ({remaining_s}s remaining)..."
                )

            if time.monotonic() >= deadline:
                raise ReleaseError(
                    f"Timed out after {args.wait_build_seconds}s waiting for build "
                    f"#{args.build_number} (version {args.version}) to become VALID.",
                    exit_code=EXIT_ERROR,
                    status="BUILD_WAIT_TIMEOUT",
                )
            time.sleep(min(poll_interval, max(1, int(deadline - time.monotonic()))))

        assert version_id is not None and build_id is not None
        attach_args = [
            "versions",
            "attach-build",
            "--version-id",
            version_id,
            "--build-id",
            build_id,
            "--output",
            "json",
        ]
        if existing_attached_build_id == build_id:
            log(
                f"Stage 7/9 [Build Wait & Attach]: Build {build_id} is already attached "
                f"to version {version_id}; skipping redundant attach."
            )
        else:
            run_asc(asc_bin, env, attach_args)
            executed_commands.append(format_cmd(attach_args))
            log(
                f"Stage 7/9 [Build Wait & Attach]: Attached build {build_id} "
                f"to version {version_id}."
            )

    # Stage 8: Hard `asc validate` Gate
    validate_args = [
        "validate",
        "--app",
        args.app_id,
        "--version-id",
        version_id or "<NEW_VERSION_ID>",
        "--platform",
        args.platform,
        "--output",
        "json",
    ]
    validation_summary: Optional[Dict[str, Any]] = None

    if args.dry_run:
        planned_commands.append(format_cmd(validate_args))
        if version_id:
            log(
                f"Stage 8/9 [Hard asc validate Gate]: DRY-RUN previewing readiness on "
                f"existing PREPARE_FOR_SUBMISSION versionId={version_id}..."
            )
            _, val_payload, _, _ = run_asc(asc_bin, env, validate_args, allow_nonzero=True)
            blocking, errors, warnings, infos, blocking_items = parse_validation_report(
                val_payload
            )
            validation_summary = {
                "blocking": blocking,
                "errors": errors,
                "warnings": warnings,
                "infos": infos,
                "blockingIssues": blocking_items,
            }
            log(
                f"Stage 8/9 [Hard asc validate Gate]: DRY-RUN preview -> "
                f"blocking={blocking}, errors={errors}, warnings={warnings}, infos={infos}."
            )
        else:
            log(
                "Stage 8/9 [Hard asc validate Gate]: DRY-RUN planned hard gate "
                "(will enforce blocking==0 && errors==0 before review submission)."
            )
    else:
        log(f"Stage 8/9 [Hard asc validate Gate]: Validating versionId={version_id}...")
        val_rc, val_payload, _, val_stderr = run_asc(
            asc_bin, env, validate_args, allow_nonzero=True
        )
        executed_commands.append(format_cmd(validate_args))
        blocking, errors, warnings, infos, blocking_items = parse_validation_report(
            val_payload
        )
        validation_summary = {
            "blocking": blocking,
            "errors": errors,
            "warnings": warnings,
            "infos": infos,
            "blockingIssues": blocking_items,
        }
        if val_rc != 0 or blocking > 0 or errors > 0:
            raise ReleaseError(
                f"Hard `asc validate` gate FAILED (rc={val_rc}, blocking={blocking}, "
                f"errors={errors}). Aborting BEFORE submitting to Apple Review.",
                exit_code=EXIT_VALIDATION_FAILED,
                status="BLOCKED_VALIDATION_FAILED",
                details={
                    "appId": args.app_id,
                    "platform": args.platform,
                    "version": args.version,
                    "versionId": version_id,
                    "buildNumber": args.build_number,
                    "buildId": build_id,
                    "validationSummary": validation_summary,
                    "stderr": redact_secrets(val_stderr.strip()),
                },
            )
        log(
            f"Stage 8/9 [Hard asc validate Gate]: PASSED "
            f"(blocking=0, errors=0, warnings={warnings}, infos={infos})."
        )

    # Stage 9: Zero-Click App Store Review Submission
    submit_args = [
        "review",
        "submit",
        "--app",
        args.app_id,
        "--version",
        args.version,
        "--build-id",
        build_id or f"<BUILD_ID_FOR_{args.build_number}>",
        "--platform",
        args.platform,
        "--confirm",
        "--output",
        "json",
    ]

    submission_id: Optional[str] = None
    if args.dry_run:
        planned_commands.append(format_cmd(submit_args))
        next_eligible_utc = fmt_utc(now_utc + timedelta(hours=args.min_hours))
        log("Stage 9/9 [Zero-Click Review Submit]: DRY-RUN complete — zero ASC mutations made.")
        status = "DRY_RUN_ELIGIBLE"
    else:
        log(
            f"Stage 9/9 [Zero-Click Review Submit]: Submitting version {args.version} "
            f"(buildId={build_id}) to Apple App Store Review..."
        )
        _, submit_payload, _, _ = run_asc(asc_bin, env, submit_args)
        executed_commands.append(format_cmd(submit_args))
        submission_id = extract_submission_id(submit_payload)
        if not submission_id:
            # Fallback lookup of the newly created submission ID
            _, sub_after, _, _ = run_asc(
                asc_bin,
                env,
                [
                    "review",
                    "submissions-list",
                    "--app",
                    args.app_id,
                    "--platform",
                    args.platform,
                    "--output",
                    "json",
                ],
                allow_nonzero=True,
            )
            if isinstance(sub_after, dict) and sub_after.get("data"):
                submission_id = str(sub_after["data"][0].get("id") or "")
        submitted_now = datetime.now(timezone.utc)
        next_eligible_utc = fmt_utc(submitted_now + timedelta(hours=args.min_hours))
        status = "SUBMITTED"
        log(
            f"Stage 9/9 [Zero-Click Review Submit]: SUBMITTED! "
            f"submissionId={submission_id}, nextEligibleWindowUTC={next_eligible_utc}"
        )

    receipt: Dict[str, Any] = {
        "mode": mode,
        "status": status,
        "appId": args.app_id,
        "platform": args.platform,
        "version": args.version,
        "versionId": version_id,
        "versionAction": version_action,
        "liveVersion": live_version_str,
        "liveVersionId": live_version_id,
        "copyFromVersion": copy_from_str,
        "releaseType": args.release_type,
        "buildNumber": str(args.build_number),
        "buildId": build_id,
        "buildState": build_state,
        "buildMarketingVersion": build_marketing_version,
        "submissionId": submission_id,
        "activeReviewGuard": "PASSED",
        "cadenceGuard": "PASSED",
        "liveAppGuard": "PASSED",
        "minHoursGuard": args.min_hours,
        "priorSubmissionId": prior_submission_id,
        "priorSubmissionDateUTC": prior_submission_utc,
        "elapsedHoursSincePrior": (
            round(elapsed_hours, 2) if elapsed_hours is not None else None
        ),
        "nextEligibleWindowUTC": next_eligible_utc,
        "whatsNewLocales": whats_new_summary,
        "validationSummary": validation_summary,
    }
    if args.dry_run:
        receipt["plannedCommands"] = planned_commands
    else:
        receipt["executedCommands"] = executed_commands
    return receipt


def main(argv: Optional[List[str]] = None) -> int:
    parser = build_arg_parser()
    args = parser.parse_args(argv)
    try:
        receipt = run_pipeline(args)
    except ReleaseError as exc:
        error_payload: Dict[str, Any] = {
            "mode": "dry_run" if args.dry_run else "confirm",
            "status": exc.status,
            "exitCode": exc.exit_code,
            "error": exc.message,
            **exc.details,
        }
        log(f"STOPPED ({exc.status}, exit {exc.exit_code}): {exc.message}")
        print(json.dumps(error_payload, indent=2, ensure_ascii=False))
        return exc.exit_code
    except Exception as exc:  # pragma: no cover - defensive catch-all
        msg = redact_secrets(str(exc))
        error_payload = {
            "mode": "dry_run" if args.dry_run else "confirm",
            "status": "UNEXPECTED_ERROR",
            "exitCode": EXIT_ERROR,
            "error": msg,
        }
        log(f"UNEXPECTED ERROR: {msg}")
        print(json.dumps(error_payload, indent=2, ensure_ascii=False))
        return EXIT_ERROR

    print_human_receipt(receipt)
    print(json.dumps(receipt, indent=2, ensure_ascii=False))
    return EXIT_OK


if __name__ == "__main__":
    sys.exit(main())
