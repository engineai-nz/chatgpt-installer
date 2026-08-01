#!/usr/bin/env bash
set -euo pipefail

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
test_root="$(mktemp -d)"
trap 'rm -rf "$test_root"' EXIT

run_assessment() {
  output_dir="$1"
  app_state="$2"
  managed_state="$3"
  memory_gb="$4"
  disk_gb="$5"

  ENGINEAI_TEST_PLATFORM=macos \
  ENGINEAI_TEST_OS_VERSION=15.6 \
  ENGINEAI_TEST_ARCH=arm64 \
  ENGINEAI_TEST_MEMORY_GB="$memory_gb" \
  ENGINEAI_TEST_DISK_GB="$disk_gb" \
  ENGINEAI_TEST_MANAGED_STATE="$managed_state" \
  ENGINEAI_TEST_APP_STATE="$app_state" \
  ENGINEAI_TEST_CHROME_STATE=present \
    bash "$repo_root/installer/assess.sh" --output "$output_dir" >/dev/null
}

run_assessment "$test_root/fresh" missing unmanaged 16 80
fresh_report="$(find "$test_root/fresh" -type f -name 'assessment-*.json' -print -quit)"
node -e '
  const report = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
  if (report.schemaVersion !== "1.0") throw new Error("schema");
  if (report.verdict !== "ready") throw new Error(`verdict ${report.verdict}`);
  if (report.routeRecommendation !== "fresh") throw new Error(`route ${report.routeRecommendation}`);
  if (report.platform !== "macos") throw new Error("platform");
' "$fresh_report"

run_assessment "$test_root/existing" present unmanaged 16 80
existing_report="$(find "$test_root/existing" -type f -name 'assessment-*.json' -print -quit)"
node -e '
  const report = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
  if (report.routeRecommendation !== "existing") throw new Error("existing route");
' "$existing_report"

run_assessment "$test_root/managed" missing managed 16 80
managed_report="$(find "$test_root/managed" -type f -name 'assessment-*.json' -print -quit)"
node -e '
  const report = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
  if (report.verdict !== "blocked") throw new Error("managed verdict");
  if (report.routeRecommendation !== "managed-review") throw new Error("managed route");
  if (!report.findings.some((item) => item.id === "machine.management" && item.status === "block")) throw new Error("managed finding");
' "$managed_report"

run_assessment "$test_root/constrained" missing unmanaged 4 5
constrained_report="$(find "$test_root/constrained" -type f -name 'assessment-*.json' -print -quit)"
node -e '
  const report = JSON.parse(require("node:fs").readFileSync(process.argv[1], "utf8"));
  if (report.verdict !== "needs-attention") throw new Error("constrained verdict");
' "$constrained_report"

no_write_dir="$test_root/no-write"
mkdir -p "$no_write_dir"
ENGINEAI_TEST_PLATFORM=macos \
ENGINEAI_TEST_OS_VERSION=15.6 \
ENGINEAI_TEST_ARCH=arm64 \
ENGINEAI_TEST_MEMORY_GB=16 \
ENGINEAI_TEST_DISK_GB=80 \
ENGINEAI_TEST_MANAGED_STATE=unmanaged \
ENGINEAI_TEST_APP_STATE=missing \
ENGINEAI_TEST_CHROME_STATE=missing \
  bash "$repo_root/installer/assess.sh" --no-write >/dev/null
if find "$no_write_dir" -type f | grep -q .; then
  printf '%s\n' 'No-write assessment created a file.' >&2
  exit 1
fi

if grep -Eiq '(customer@example|password=|sk-[A-Za-z0-9]|BEGIN .*PRIVATE KEY)' "$fresh_report"; then
  printf '%s\n' 'Assessment report contains a forbidden pattern.' >&2
  exit 1
fi

printf '%s\n' 'macOS assessment routes passed.'
