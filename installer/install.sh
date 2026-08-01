#!/usr/bin/env bash
# Approval-gated ChatGPT Desktop install handoff for macOS.
#
# This script preserves existing installs. For a fresh route it opens OpenAI's
# official download page only after the device owner approval flag is supplied.
# It does not download a package, mount a disk image, move an app, sign in,
# grant permissions, enable plugins, or touch ChatGPT data.

set -u
set -o pipefail

TOOL_VERSION="0.1.0"
APPROVED_INSTALL=0
DRY_RUN=0
OUTPUT_DIRECTORY=""
OFFICIAL_DOWNLOAD_URL='https://chatgpt.com/download/'

while [ "$#" -gt 0 ]; do
  case "$1" in
    --approved-install)
      APPROVED_INSTALL=1
      shift
      ;;
    --dry-run)
      DRY_RUN=1
      shift
      ;;
    --output)
      [ "$#" -ge 2 ] || { printf '%s\n' 'Missing value for --output' >&2; exit 2; }
      OUTPUT_DIRECTORY="$2"
      shift 2
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

platform="${ENGINEAI_TEST_PLATFORM:-$(uname -s 2>/dev/null || true)}"
if [ "$platform" != 'Darwin' ] && [ "$platform" != 'macos' ]; then
  printf '%s\n' 'This entry point is for macOS. Use installer/install.ps1 on Windows.' >&2
  exit 2
fi

if [ -n "${ENGINEAI_TEST_APP_STATE:-}" ]; then
  if [ "$ENGINEAI_TEST_APP_STATE" = 'present' ]; then existing=1; else existing=0; fi
elif [ -d '/Applications/ChatGPT.app' ] || [ -d "$HOME/Applications/ChatGPT.app" ]; then
  existing=1
else
  existing=0
fi

printf '%s\n' 'Engine AI ChatGPT Desktop install route'
printf 'Official source: %s\n' "$OFFICIAL_DOWNLOAD_URL"

if [ "$existing" -eq 1 ]; then
  printf '\n%s\n' 'Existing ChatGPT Desktop detected. No reinstall or configuration change was made.'
  printf '%s\n' 'Continue with the existing-install audit in docs/operator-runbook.md.'
  exit 0
fi

if [ "$DRY_RUN" -eq 1 ]; then
  printf '\nDry run only. After customer approval this script would open:\n%s\n' "$OFFICIAL_DOWNLOAD_URL"
  exit 0
fi

if [ "$APPROVED_INSTALL" -ne 1 ]; then
  printf '\n%s\n' 'STOP: ChatGPT Desktop is not installed.'
  printf '%s\n' 'The device owner or IT administrator must approve the named install first.'
  printf '%s\n' 'After approval, rerun with --approved-install. No change was made.'
  exit 3
fi

if [ "${ENGINEAI_TEST_NO_OPEN:-0}" = '1' ]; then
  printf '\n%s\n' 'Test mode: approval was accepted; the official download page was not opened.'
else
  command -v open >/dev/null 2>&1 || { printf '%s\n' 'macOS open command is unavailable.' >&2; exit 4; }
  open "$OFFICIAL_DOWNLOAD_URL" || { printf '%s\n' 'Could not open the official download page.' >&2; exit 4; }
  printf '\n%s\n' 'The official ChatGPT download page is open.'
fi

if [ -z "$OUTPUT_DIRECTORY" ]; then
  OUTPUT_DIRECTORY="$HOME/.engineai-chatgpt-installer/install"
fi
mkdir -p "$OUTPUT_DIRECTORY" || { printf '%s\n' 'Could not create receipt directory.' >&2; exit 5; }
timestamp="$(date -u '+%Y%m%dT%H%M%SZ')"
generated_at="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
receipt_path="$OUTPUT_DIRECTORY/install-$timestamp.json"
printf '%s\n' "{\"schemaVersion\":\"1.0\",\"toolVersion\":\"$TOOL_VERSION\",\"generatedAt\":\"$generated_at\",\"platform\":\"macos\",\"route\":\"fresh\",\"status\":\"download-handoff-opened\",\"packageSource\":\"OpenAI official download page\",\"recovery\":[\"Review and revoke ChatGPT permissions and connectors in the current product controls.\",\"Move ChatGPT.app to Trash only if the device owner approves uninstalling it.\",\"Do not delete local project files or customer data as part of recovery.\"]}" > "$receipt_path"

printf 'Receipt: %s\n' "$receipt_path"
printf '%s\n' 'Next: the customer completes the app install, opens it manually, signs in, verifies account/workspace, and keeps Ask for approval enabled.'
printf '%s\n' 'Completion is not proven until the operator runbook handover checks pass.'
