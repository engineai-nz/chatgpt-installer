#!/usr/bin/env bash
set -euo pipefail

if ! command -v powershell.exe >/dev/null 2>&1; then
  printf '%s\n' 'SKIP: Windows PowerShell is not available.'
  exit 0
fi

repo_root="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"
windows_root="$(wslpath -w "$repo_root")"
windows_test="$(wslpath -w "$repo_root/tests/windows-smoke.ps1")"

powershell.exe -NoProfile -ExecutionPolicy Bypass -File "$windows_test" -RepositoryRoot "$windows_root"
