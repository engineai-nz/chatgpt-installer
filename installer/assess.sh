#!/usr/bin/env bash
# Engine AI ChatGPT machine assessment for macOS.
#
# READ-ONLY CONTRACT
# - Writes only a redacted report under the selected output directory.
# - Does not read customer files, browser history, ChatGPT data, account data,
#   credentials, environment-variable values, or application configuration.
# - All machine interrogation is isolated in probe_* functions so tests can
#   replace it with deterministic environment overrides.

set -u
set -o pipefail

TOOL_VERSION="0.1.0"
OUTPUT_DIRECTORY=""
NO_WRITE=0

while [ "$#" -gt 0 ]; do
  case "$1" in
    --output)
      [ "$#" -ge 2 ] || { printf '%s\n' 'Missing value for --output' >&2; exit 2; }
      OUTPUT_DIRECTORY="$2"
      shift 2
      ;;
    --no-write)
      NO_WRITE=1
      shift
      ;;
    *)
      printf 'Unknown option: %s\n' "$1" >&2
      exit 2
      ;;
  esac
done

json_escape() {
  printf '%s' "$1" | sed -e 's/\\/\\\\/g' -e 's/"/\\"/g'
}

probe_platform() {
  if [ -n "${ENGINEAI_TEST_PLATFORM:-}" ]; then
    printf '%s' "$ENGINEAI_TEST_PLATFORM"
  else
    uname -s 2>/dev/null || true
  fi
}

probe_os_version() {
  if [ -n "${ENGINEAI_TEST_OS_VERSION:-}" ]; then
    printf '%s' "$ENGINEAI_TEST_OS_VERSION"
  else
    sw_vers -productVersion 2>/dev/null || true
  fi
}

probe_architecture() {
  if [ -n "${ENGINEAI_TEST_ARCH:-}" ]; then
    printf '%s' "$ENGINEAI_TEST_ARCH"
  else
    uname -m 2>/dev/null || true
  fi
}

probe_memory_gb() {
  if [ -n "${ENGINEAI_TEST_MEMORY_GB:-}" ]; then
    printf '%s' "$ENGINEAI_TEST_MEMORY_GB"
    return
  fi
  bytes="$(sysctl -n hw.memsize 2>/dev/null || true)"
  if [ -n "$bytes" ]; then
    awk -v b="$bytes" 'BEGIN { printf "%.1f", b / 1073741824 }'
  fi
}

probe_disk_free_gb() {
  if [ -n "${ENGINEAI_TEST_DISK_GB:-}" ]; then
    printf '%s' "$ENGINEAI_TEST_DISK_GB"
    return
  fi
  df -Pk "$HOME" 2>/dev/null | awk 'NR == 2 { printf "%.1f", $4 / 1048576 }'
}

probe_managed() {
  if [ -n "${ENGINEAI_TEST_MANAGED_STATE:-}" ]; then
    [ "$ENGINEAI_TEST_MANAGED_STATE" = "managed" ] && printf 'yes' || printf 'no'
    return
  fi
  enrollment="$(profiles status -type enrollment 2>/dev/null || true)"
  if printf '%s' "$enrollment" | grep -Eiq '(MDM enrollment: Yes|Enrolled via DEP: Yes)'; then
    printf 'yes'
  else
    printf 'no'
  fi
}

probe_chatgpt_installed() {
  if [ -n "${ENGINEAI_TEST_APP_STATE:-}" ]; then
    [ "$ENGINEAI_TEST_APP_STATE" = "present" ] && printf 'yes' || printf 'no'
    return
  fi
  if [ -d '/Applications/ChatGPT.app' ] || [ -d "$HOME/Applications/ChatGPT.app" ]; then
    printf 'yes'
  else
    printf 'no'
  fi
}

probe_chrome_installed() {
  if [ -n "${ENGINEAI_TEST_CHROME_STATE:-}" ]; then
    [ "$ENGINEAI_TEST_CHROME_STATE" = "present" ] && printf 'yes' || printf 'no'
    return
  fi
  if [ -d '/Applications/Google Chrome.app' ] || [ -d "$HOME/Applications/Google Chrome.app" ]; then
    printf 'yes'
  else
    printf 'no'
  fi
}

FINDINGS=""
CONSOLE_LINES=""
FINDING_COUNT=0
BLOCK_COUNT=0
WARN_COUNT=0

add_finding() {
  id="$1"
  status="$2"
  message="$3"
  remediation="$4"

  if [ "$status" = 'block' ]; then BLOCK_COUNT=$((BLOCK_COUNT + 1)); fi
  if [ "$status" = 'warn' ]; then WARN_COUNT=$((WARN_COUNT + 1)); fi

  item="{\"id\":\"$(json_escape "$id")\",\"status\":\"$(json_escape "$status")\",\"message\":\"$(json_escape "$message")\",\"remediation\":"
  if [ -n "$remediation" ]; then
    item="$item\"$(json_escape "$remediation")\"}"
  else
    item="${item}null}"
  fi
  if [ "$FINDING_COUNT" -gt 0 ]; then FINDINGS="$FINDINGS,"; fi
  FINDINGS="$FINDINGS$item"
  CONSOLE_LINES="${CONSOLE_LINES}[$status] $message\n"
  FINDING_COUNT=$((FINDING_COUNT + 1))
}

platform="$(probe_platform)"
if [ "$platform" != 'Darwin' ] && [ "$platform" != 'macos' ]; then
  printf '%s\n' 'This assessment is for macOS. Use installer/assess.ps1 on Windows.' >&2
  exit 2
fi

os_version="$(probe_os_version)"
if [ -n "$os_version" ]; then
  add_finding 'machine.os' 'info' "macOS $os_version. Confirm current product requirements before install." ''
else
  add_finding 'machine.os' 'info' 'macOS version could not be determined.' ''
fi

architecture="$(probe_architecture)"
case "$architecture" in
  x86_64|arm64)
    add_finding 'machine.architecture' 'pass' "Architecture: $architecture." ''
    ;;
  *)
    add_finding 'machine.architecture' 'block' "Architecture: ${architecture:-unknown}." 'Use ChatGPT on the web or confirm a supported desktop build.'
    ;;
esac

memory_gb="$(probe_memory_gb)"
if [ -z "$memory_gb" ]; then
  add_finding 'machine.memory' 'info' 'Memory could not be determined.' ''
elif awk -v value="$memory_gb" 'BEGIN { exit !(value >= 8) }'; then
  add_finding 'machine.memory' 'pass' "$memory_gb GB RAM. Engine AI's onboarding floor is 8 GB." ''
else
  add_finding 'machine.memory' 'warn' "$memory_gb GB RAM. Engine AI's onboarding floor is 8 GB." 'Prefer web-only onboarding or expect constrained local performance.'
fi

disk_gb="$(probe_disk_free_gb)"
if [ -z "$disk_gb" ]; then
  add_finding 'machine.disk' 'info' 'Free disk space could not be determined.' ''
elif awk -v value="$disk_gb" 'BEGIN { exit !(value >= 10) }'; then
  add_finding 'machine.disk' 'pass' "$disk_gb GB free. Engine AI's onboarding floor is 10 GB." ''
else
  add_finding 'machine.disk' 'warn' "$disk_gb GB free. Engine AI's onboarding floor is 10 GB." 'Free at least 10 GB before installing local software.'
fi

managed="$(probe_managed)"
if [ "$managed" = 'yes' ]; then
  add_finding 'machine.management' 'block' 'Device-management signals were detected. No organisation or account identifiers were recorded.' 'Stop and obtain approval from the customer IT administrator.'
else
  add_finding 'machine.management' 'pass' 'No MDM enrollment signal was detected by this assessment.' ''
fi

chatgpt="$(probe_chatgpt_installed)"
if [ "$chatgpt" = 'yes' ]; then
  add_finding 'product.chatgpt-desktop' 'pass' 'ChatGPT.app was detected in a standard Applications folder.' ''
else
  add_finding 'product.chatgpt-desktop' 'info' 'ChatGPT Desktop was not detected in a standard Applications folder.' ''
fi

chrome="$(probe_chrome_installed)"
if [ "$chrome" = 'yes' ]; then
  add_finding 'browser.chrome' 'pass' 'Google Chrome is installed.' ''
else
  add_finding 'browser.chrome' 'info' 'Google Chrome was not detected. It is optional unless the approved workflow needs the customer Chrome profile.' ''
fi

if [ "$BLOCK_COUNT" -gt 0 ]; then
  verdict='blocked'
elif [ "$WARN_COUNT" -gt 0 ]; then
  verdict='needs-attention'
else
  verdict='ready'
fi

if [ "$managed" = 'yes' ]; then
  route='managed-review'
elif [ "$chatgpt" = 'yes' ]; then
  route='existing'
else
  route='fresh'
fi

generated_at="$(date -u '+%Y-%m-%dT%H:%M:%SZ')"
json="{\"schemaVersion\":\"1.0\",\"toolVersion\":\"$TOOL_VERSION\",\"generatedAt\":\"$generated_at\",\"platform\":\"macos\",\"verdict\":\"$verdict\",\"routeRecommendation\":\"$route\",\"findings\":[$FINDINGS]}"

printf '\n%s\n' 'Engine AI ChatGPT assessment'
printf 'Verdict: %s\n' "$verdict"
printf 'Recommended route: %s\n\n' "$route"
printf '%b' "$CONSOLE_LINES"

if [ "$NO_WRITE" -eq 0 ]; then
  if [ -z "$OUTPUT_DIRECTORY" ]; then
    OUTPUT_DIRECTORY="$HOME/.engineai-chatgpt-installer/assess"
  fi
  mkdir -p "$OUTPUT_DIRECTORY" || { printf '%s\n' 'Could not create report directory.' >&2; exit 5; }
  timestamp="$(date -u '+%Y%m%dT%H%M%SZ')"
  report_path="$OUTPUT_DIRECTORY/assessment-$timestamp.json"
  printf '%s\n' "$json" > "$report_path" || { printf '%s\n' 'Could not write report.' >&2; exit 5; }
  printf '\nRedacted report: %s\n' "$report_path"
fi
