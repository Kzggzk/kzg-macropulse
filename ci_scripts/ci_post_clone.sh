#!/usr/bin/env bash
# Apple Xcode Cloud post-clone hook for MacroPulse.
# Automatically installs XcodeGen (if absent), generates MacroPulse.xcodeproj
# from project.yml, and enables Apple-managed Automatic Signing inside the
# generated .xcodeproj when running on Xcode Cloud (CI_XCODE_CLOUD=TRUE)
# while keeping project.yml untouched for GitHub Actions manual signing.

set -euo pipefail

export PATH="/opt/homebrew/bin:/usr/local/bin:${PATH}"

REPO_ROOT="${CI_PRIMARY_REPOSITORY_PATH:-$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)}"
cd "${REPO_ROOT}"

echo "[ci_post_clone] Repo root: ${REPO_ROOT}"

if [ ! -f "${REPO_ROOT}/project.yml" ]; then
  echo "[ci_post_clone] ERROR: project.yml not found in ${REPO_ROOT}" >&2
  exit 1
fi

if ! command -v xcodegen >/dev/null 2>&1; then
  echo "[ci_post_clone] Installing XcodeGen via Homebrew..."
  HOMEBREW_NO_AUTO_UPDATE=1 HOMEBREW_NO_INSTALL_CLEANUP=1 brew install xcodegen
else
  echo "[ci_post_clone] XcodeGen already installed: $(command -v xcodegen)"
fi

echo "[ci_post_clone] XcodeGen version: $(xcodegen --version)"
echo "[ci_post_clone] Generating MacroPulse.xcodeproj from project.yml..."
xcodegen generate --spec "${REPO_ROOT}/project.yml"

PBXPROJ="${REPO_ROOT}/MacroPulse.xcodeproj/project.pbxproj"
if [ ! -f "${PBXPROJ}" ]; then
  echo "[ci_post_clone] ERROR: ${PBXPROJ} was not generated." >&2
  exit 1
fi

if [ "${CI_XCODE_CLOUD:-}" = "TRUE" ]; then
  echo "[ci_post_clone] CI_XCODE_CLOUD=TRUE detected: switching generated project Release signing to Automatic (Team M28HS2882B)..."
  python3 - "${PBXPROJ}" <<'PY'
import re
import sys
from pathlib import Path

pbx_path = Path(sys.argv[1])
text = pbx_path.read_text(encoding="utf-8")
text = text.replace("CODE_SIGN_STYLE = Manual;", "CODE_SIGN_STYLE = Automatic;")
text = re.sub(r'^\s*CODE_SIGN_IDENTITY\s*=\s*"Apple Distribution";\s*\n', "", text, flags=re.MULTILINE)
text = re.sub(r'^\s*PROVISIONING_PROFILE_SPECIFIER\s*=\s*[^;]+;\s*\n', "", text, flags=re.MULTILINE)
pbx_path.write_text(text, encoding="utf-8")
PY
fi

echo "[ci_post_clone] Ready: ${REPO_ROOT}/MacroPulse.xcodeproj"
