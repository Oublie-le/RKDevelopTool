#!/usr/bin/env bash
set -euo pipefail

SCRIPT_DIR="$(cd "$(dirname "${BASH_SOURCE[0]}")" && pwd)"
REPO_ROOT="$(cd "${SCRIPT_DIR}/.." && pwd)"
APP_PATH="${1:-${REPO_ROOT}/build/RKDevelopTool.app}"
APP_BINARY="${APP_PATH}/Contents/MacOS/RKDevelopTool"
EMBEDDED_TOOL="${APP_PATH}/Contents/Resources/upgrade_tool"
SOURCE_ICON="${REPO_ROOT}/Resources/AppIcon.icns"
EMBEDDED_ICON="${APP_PATH}/Contents/Resources/AppIcon.icns"
INFO_PLIST="${APP_PATH}/Contents/Info.plist"

fail() {
  printf 'verify: %s\n' "$*" >&2
  exit 1
}

[[ -d "${APP_PATH}" ]] || fail "app bundle not found: ${APP_PATH}"
[[ -x "${APP_BINARY}" ]] || fail "app executable is missing or not executable"
[[ -x "${EMBEDDED_TOOL}" ]] || fail "injected upgrade_tool is missing or not executable"
[[ -f "${SOURCE_ICON}" ]] || fail "source AppIcon.icns is missing"
[[ -f "${EMBEDDED_ICON}" ]] || fail "embedded AppIcon.icns is missing"
[[ -f "${INFO_PLIST}" ]] || fail "Info.plist is missing"

plutil -lint "${INFO_PLIST}"
lipo "${APP_BINARY}" -verify_arch arm64 x86_64
lipo "${EMBEDDED_TOOL}" -verify_arch arm64 x86_64

cmp -s "${SOURCE_ICON}" "${EMBEDDED_ICON}" || fail "embedded AppIcon.icns differs from Resources/AppIcon.icns"
codesign --verify --deep --strict --verbose=2 "${APP_PATH}"

bundle_id=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIdentifier' "${INFO_PLIST}")
bundle_version=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleShortVersionString' "${INFO_PLIST}")
bundle_icon=$(/usr/libexec/PlistBuddy -c 'Print :CFBundleIconFile' "${INFO_PLIST}")
[[ -n "${bundle_id}" ]] || fail "CFBundleIdentifier must not be empty"
[[ -n "${bundle_version}" ]] || fail "CFBundleShortVersionString must not be empty"
[[ "${bundle_icon}" == "AppIcon.icns" ]] || fail "CFBundleIconFile must be AppIcon.icns"

printf 'Verified %s %s (%s)\n' "${bundle_id}" "${bundle_version}" "$(lipo -archs "${APP_BINARY}")"
