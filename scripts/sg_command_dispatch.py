#!/usr/bin/env python3
"""
Local CLI Bridge to Singapore 365x24 KZG iOS Autopilot (`sg-console`).

Capabilities (over passwordless `ssh -o BatchMode=yes sg-console`):
  - `--status`        Fetch & render live fleet telemetry from `latest_status.json`
  - `--enqueue`       Route an `@MacroPulse` / `@SiliconPulse` / `@Pulse23`
                      directive into the Singapore "言出法随" Command Inbox
  - `--list-queue`    Inspect queued/recent directives on `sg-console`
  - `--check-release` Run remote `auto_release_asc.py --dry-run` (or summarize
                      72h release eligibility across the monitored fleet)
  - `--run-watchdog`  Trigger an immediate watchdog sweep on `sg-console`

Security: Never prints, reads, or exposes SSH private keys or ASC `.p8` keys.
"""

from __future__ import annotations

import argparse
import json
import shlex
import subprocess
import sys
from typing import Any, Dict, List, Optional

SSH_ALIAS = "sg-console"
REMOTE_BASE = "/home/ubuntu/kzg-ios-autopilot"
REMOTE_ASC_CONFIG = "/home/ubuntu/.secrets/kzg-ios-autopilot/config.json"


def run_ssh(remote_cmd: str, *, timeout: int = 60) -> subprocess.CompletedProcess[str]:
    return subprocess.run(
        [
            "ssh",
            "-o",
            "BatchMode=yes",
            "-o",
            "ConnectTimeout=10",
            SSH_ALIAS,
            remote_cmd,
        ],
        capture_output=True,
        text=True,
        timeout=timeout,
        check=False,
    )


def parse_json_payload(raw: str) -> Any:
    stripped = raw.strip()
    if not stripped:
        return None
    try:
        return json.loads(stripped)
    except json.JSONDecodeError:
        for idx, ch in enumerate(stripped):
            if ch in "{[":
                try:
                    return json.loads(stripped[idx:])
                except json.JSONDecodeError:
                    continue
        return None


def fetch_remote_status() -> Dict[str, Any]:
    proc = run_ssh(f"cat {shlex.quote(REMOTE_BASE + '/state/latest_status.json')}")
    if proc.returncode != 0:
        raise RuntimeError(
            f"Failed to read remote latest_status.json (rc={proc.returncode}): "
            f"{(proc.stderr or proc.stdout).strip()}"
        )
    data = parse_json_payload(proc.stdout)
    if not isinstance(data, dict):
        raise RuntimeError("Remote latest_status.json did not contain valid JSON.")
    return data


def render_status(doc: Dict[str, Any]) -> None:
    print("=" * 72)
    print(f"KZG iOS FLEET TELEMETRY ({doc.get('host', SSH_ALIAS)})")
    print("=" * 72)
    print(f"Checked At      : {doc.get('checkedAtCST')} ({doc.get('checkedAtUTC')})")
    print(f"ASC CLI Version : {doc.get('ascVersion')}")
    print(f"Errors          : {doc.get('errorCount', 0)}")
    print("-" * 72)
    for app in doc.get("apps") or []:
        rw = app.get("releaseWindow") or {}
        rr = app.get("ratingsAndReviews") or {}
        bw = app.get("buildWatcher") or {}
        lb = app.get("latestBuild") or {}
        elapsed = rw.get("elapsedHoursSincePrior")
        elapsed_str = f"{elapsed}h / {rw.get('minHours', 72):g}h" if elapsed is not None else "no prior COMPLETE submission"
        print(f"#{app.get('fleetRank')} {app.get('tag')} ({app.get('appId')}) — {app.get('name')}")
        print(
            f"   Live Version  : {app.get('liveVersion') or 'NOT LIVE YET'} | "
            f"ASC Health: {app.get('ascHealth')} | TestFlight: {app.get('testflightState')}"
        )
        print(
            f"   Latest Build  : v{lb.get('marketingVersion', '?')} #{lb.get('buildNumber', '?')} "
            f"({lb.get('processingState', '?')}, uploaded={lb.get('uploadedDate', '?')})"
        )
        print(
            f"   72h Guard     : elapsed={elapsed_str} | eligibleNow={rw.get('eligibleNow')} | "
            f"activeReviews={rw.get('activeReviewCount')} | nextWindowUTC={rw.get('nextEligibleWindowUTC')}"
        )
        print(
            f"   Ratings/Revs  : {rr.get('ratingCount', 0)} ratings (Δ{rr.get('ratingCountDelta', 0):+d}, "
            f"avg {rr.get('averageRating', 0.0)}) | {rr.get('reviewCount', 0)} reviews "
            f"(Δ{rr.get('reviewCountDelta', 0):+d}) | storefrontPublished={rr.get('storefrontPublished')}"
        )
        print(
            f"   Build Watcher : {bw.get('decision')} (auto_release_enabled={bw.get('autoReleaseEnabled')})"
        )
    mf = doc.get("marketFeeds") or {}
    cf = mf.get("cryptoFallbacks") or {}
    print("-" * 72)
    print(
        f"Market Feeds    : Yahoo v8 {mf.get('yahooOkCount', 0)}/{mf.get('yahooTotalCount', 16)} OK "
        f"[{mf.get('status')}] (HTTP 429s={mf.get('yahooHttp429Count', 0)}) | "
        f"Crypto Fallbacks {cf.get('okCount', 0)}/{cf.get('totalCount', 4)} OK"
    )
    if mf.get("note"):
        print(f"   Feed Note    : {mf['note']}")
    ci = doc.get("commandInbox") or {}
    print(
        f"Command Inbox   : total={ci.get('total', 0)} | queued={ci.get('queued', 0)} | "
        f"byApp={ci.get('byApp', {})}"
    )
    print("=" * 72)


def cmd_enqueue(directive: str, priority: str, as_json: bool) -> int:
    remote_cmd = (
        f"python3 {shlex.quote(REMOTE_BASE + '/command_router.py')} enqueue "
        f"{shlex.quote(directive)} --priority {shlex.quote(priority)} --source sg_command_dispatch"
    )
    proc = run_ssh(remote_cmd)
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr or proc.stdout)
        return proc.returncode
    payload = parse_json_payload(proc.stdout)
    if as_json or not isinstance(payload, dict):
        print(proc.stdout.strip())
    else:
        print(
            f"[ENQUEUED] id={payload['id']} | target={payload['targetTag']} "
            f"({payload.get('appId') or 'unregistered'}) | priority={payload['priority']} | "
            f"status={payload['status']} | at={payload['createdAtCST']}"
        )
        print(f"           instruction={payload['instruction']}")
    return 0


def cmd_list_queue(app_filter: Optional[str], status_filter: Optional[str], limit: int, as_json: bool) -> int:
    parts = [
        "python3",
        f"{REMOTE_BASE}/command_router.py",
        "list",
        "--limit",
        str(limit),
    ]
    if app_filter:
        parts.extend(["--app", app_filter])
    if status_filter:
        parts.extend(["--status", status_filter])
    proc = run_ssh(shlex.join(parts))
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr or proc.stdout)
        return proc.returncode
    if as_json:
        print(proc.stdout.strip())
        return 0
    payload = parse_json_payload(proc.stdout) or {}
    items = payload.get("items") or []
    print(f"Command Queue ({len(items)} shown / {payload.get('totalMatching', len(items))} matching):")
    for it in items:
        print(
            f"  - [{it.get('status')}] {it.get('id')} | {it.get('targetTag')} | "
            f"{it.get('priority')} | {it.get('createdAtCST')} | {it.get('instruction')}"
        )
    return 0


def cmd_check_release(
    app_id: str,
    version: str,
    build_number: str,
    metadata_dir: Optional[str],
    min_hours: float,
    as_json: bool,
) -> int:
    md = metadata_dir or f"{REMOTE_BASE}/metadata"
    remote_cmd = (
        f"cd {shlex.quote(REMOTE_BASE)} && "
        f"ASC_BYPASS_KEYCHAIN=1 ASC_CONFIG_PATH={shlex.quote(REMOTE_ASC_CONFIG)} "
        f"python3 {shlex.quote(REMOTE_BASE + '/auto_release_asc.py')} "
        f"--app-id {shlex.quote(app_id)} "
        f"--version {shlex.quote(version)} "
        f"--build-number {shlex.quote(build_number)} "
        f"--metadata-dir {shlex.quote(md)} "
        f"--min-hours {shlex.quote(str(min_hours))} "
        f"--dry-run"
    )
    proc = run_ssh(remote_cmd, timeout=90)
    payload = parse_json_payload(proc.stdout)
    if as_json:
        if payload is not None:
            print(json.dumps(payload, indent=2, ensure_ascii=False))
        else:
            print(proc.stdout.strip())
    else:
        if proc.stderr.strip():
            sys.stderr.write(proc.stderr)
        if isinstance(payload, dict):
            print(
                f"[CHECK-RELEASE] status={payload.get('status')} | appId={payload.get('appId')} | "
                f"target=v{payload.get('version')} (#{payload.get('buildNumber')}) | "
                f"live={payload.get('liveVersion')} | elapsed={payload.get('elapsedHoursSincePrior')}h | "
                f"activeReviewGuard={payload.get('activeReviewGuard')} | "
                f"cadenceGuard={payload.get('cadenceGuard')} | buildState={payload.get('buildState')}"
            )
        else:
            print(proc.stdout.strip())
    return proc.returncode


def cmd_run_watchdog() -> int:
    proc = run_ssh("systemctl --user start kzg-ios-watchdog.service", timeout=90)
    if proc.returncode != 0:
        sys.stderr.write(proc.stderr or proc.stdout)
        return proc.returncode
    doc = fetch_remote_status()
    render_status(doc)
    return 0


def build_parser() -> argparse.ArgumentParser:
    parser = argparse.ArgumentParser(
        description="Local CLI bridge to Singapore 365x24 KZG iOS Autopilot (`sg-console`)."
    )
    action = parser.add_mutually_exclusive_group(required=True)
    action.add_argument(
        "--status",
        action="store_true",
        help="Fetch and display remote latest_status.json fleet telemetry",
    )
    action.add_argument(
        "--enqueue",
        metavar="DIRECTIVE",
        help='Enqueue a directive (e.g. "@MacroPulse Polish light-mode typography")',
    )
    action.add_argument(
        "--list-queue",
        action="store_true",
        help="List queued/recent directives from sg-console command inbox",
    )
    action.add_argument(
        "--check-release",
        action="store_true",
        help="Run remote auto_release_asc.py --dry-run on sg-console",
    )
    action.add_argument(
        "--run-watchdog",
        action="store_true",
        help="Trigger an immediate remote watchdog sweep and show updated telemetry",
    )

    parser.add_argument(
        "--priority",
        default="auto",
        choices=("auto", "major_chat", "72h_feature", "daily_micro"),
        help="Priority override for --enqueue (default: auto)",
    )
    parser.add_argument("--app", default=None, help="App slug/tag filter for --list-queue")
    parser.add_argument("--queue-status", default=None, help="Status filter for --list-queue")
    parser.add_argument("--limit", type=int, default=20, help="Max items for --list-queue")

    parser.add_argument("--app-id", default="6842953726", help="ASC App ID for --check-release (default: 6842953726)")
    parser.add_argument("--version", default="1.02", help="Target version for --check-release (default: 1.02)")
    parser.add_argument("--build-number", default="18", help="Target build number for --check-release (default: 18)")
    parser.add_argument("--metadata-dir", default=None, help="Remote metadata dir for --check-release")
    parser.add_argument("--min-hours", type=float, default=72.0, help="72h cadence guard hours (default: 72.0)")
    parser.add_argument("--json", action="store_true", help="Emit raw JSON output")
    return parser


def main(argv: Optional[List[str]] = None) -> int:
    args = build_parser().parse_args(argv)
    try:
        if args.status:
            doc = fetch_remote_status()
            if args.json:
                print(json.dumps(doc, indent=2, ensure_ascii=False))
            else:
                render_status(doc)
            return 0
        if args.enqueue:
            return cmd_enqueue(args.enqueue, args.priority, args.json)
        if args.list_queue:
            return cmd_list_queue(args.app, args.queue_status, args.limit, args.json)
        if args.check_release:
            return cmd_check_release(
                args.app_id,
                args.version,
                args.build_number,
                args.metadata_dir,
                args.min_hours,
                args.json,
            )
        if args.run_watchdog:
            return cmd_run_watchdog()
    except Exception as exc:
        sys.stderr.write(f"[sg_command_dispatch] ERROR: {exc}\n")
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main())
