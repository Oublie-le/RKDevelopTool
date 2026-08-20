#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
APP_PATH="${1:-${REPO_ROOT}/build/RKDevelopTool.app}"
OUTPUT_DIR="${2:-${REPO_ROOT}/dist}"
DMG_PATH="${3:-${OUTPUT_DIR}/RKDevelopTool-macOS-universal.dmg}"

if [[ ! -d "${APP_PATH}" ]]; then
  printf 'package: app bundle not found: %s\n' "${APP_PATH}" >&2
  printf 'build it first: make app UPGRADE_TOOL_PATH=/absolute/path/to/upgrade_tool\n' >&2
  exit 1
fi

mkdir -p "${OUTPUT_DIR}"
"${SCRIPT_DIR}/verify.sh" "${APP_PATH}"

hdiutil create \
  -volname RKDevelopTool \
  -srcfolder "${APP_PATH}" \
  -format UDZO \
  -ov \
  "${DMG_PATH}"
hdiutil verify "${DMG_PATH}"

dmg_directory="$(cd "$(dirname "${DMG_PATH}")" && pwd)"
dmg_name="$(basename "${DMG_PATH}")"
(
  cd "${dmg_directory}"
  shasum -a 256 "${dmg_name}" > "${dmg_name}.sha256"
)

printf 'Packaged %s\n' "${DMG_PATH}"
printf 'Checksum %s.sha256\n' "${DMG_PATH}"
