#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT

set +e
missing_output="$(ENGINEAI_TEST_PLATFORM=macos ENGINEAI_TEST_APP_STATE=missing bash "$repo_root/installer/install.sh" 2>&1)"
missing_code=$?
set -e
if [ "$missing_code" -ne 3 ]; then
  printf 'Expected approval stop code 3, got %s\n' "$missing_code" >&2
  exit 1
fi
printf '%s' "$missing_output" | grep -q 'No change was made'

existing_output="$(ENGINEAI_TEST_PLATFORM=macos ENGINEAI_TEST_APP_STATE=present bash "$repo_root/installer/install.sh")"
printf '%s' "$existing_output" | grep -q 'No reinstall or configuration change was made'

dry_output="$(ENGINEAI_TEST_PLATFORM=macos ENGINEAI_TEST_APP_STATE=missing bash "$repo_root/installer/install.sh" --dry-run)"
printf '%s' "$dry_output" | grep -q 'https://chatgpt.com/download/'

approved_output="$(ENGINEAI_TEST_PLATFORM=macos ENGINEAI_TEST_APP_STATE=missing ENGINEAI_TEST_NO_OPEN=1 bash "$repo_root/installer/install.sh" --approved-install --output "$test_root/approved")"
printf '%s' "$approved_output" | grep -q 'official download page was not opened'
receipt="$(find "$test_root/approved" -type f -name 'install-*.json' -print -quit)"
node -e '
  const receipt = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
  if (receipt.status !== "download-handoff-opened") throw new Error("receipt status");
  if (receipt.platform !== "macos") throw new Error("receipt platform");
' "$receipt"

printf '%s\n' 'macOS install approval routes passed.'
