<#
.SYNOPSIS
  Approval-gated ChatGPT Desktop install route for Windows.

.DESCRIPTION
  Preserves an existing installation. A fresh install runs only when the
  customer-owned -ApprovedInstall flag is supplied. The script never signs in,
  launches OAuth, grants permissions, enables plugins, or changes ChatGPT data.

.EXAMPLE
  .\install.ps1 -DryRun

.EXAMPLE
  .\install.ps1 -ApprovedInstall
#>

param(
  [switch] $ApprovedInstall,
  [switch] $DryRun,
  [string] $OutputDirectory = ''
)

$ErrorActionPreference = 'Stop'
$script:ToolVersion = '0.1.0'
$script:OfficialStoreId = '9PLM9XGG6VKS'

function Test-ExistingChatGPTDesktop {
  if ($env:ENGINEAI_TEST_APP_STATE) {
    return $env:ENGINEAI_TEST_APP_STATE -eq 'present'
  }

  try {
    $package = Get-AppxPackage -ErrorAction SilentlyContinue |
      Where-Object {
        $_.Name -match 'ChatGPT' -or
        $_.PackageFullName -match 'ChatGPT'
      } |
      Select-Object -First 1
    if ($package) { return $true }
  } catch { }

  foreach ($root in @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
  )) {
    try {
      if ((Test-Path $root) -and (Get-ChildItem -Path $root -Filter '*ChatGPT*.lnk' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1)) {
        return $true
      }
    } catch { }
  }

  return $false
}

function Write-InstallReceipt {
  param(
    [Parameter(Mandatory)] [string] $Status,
    [Parameter(Mandatory)] [string] $Route,
    [string] $Destination = ''
  )

  if (-not $Destination) {
    $Destination = Join-Path $HOME '.engineai-chatgpt-installer\install'
  }
  [IO.Directory]::CreateDirectory($Destination) | Out-Null
  $timestamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
  $path = Join-Path $Destination "install-$timestamp.json"
  $receipt = [ordered]@{
    schemaVersion = '1.0'
    toolVersion   = $script:ToolVersion
    generatedAt   = (Get-Date).ToUniversalTime().ToString('o')
    platform      = 'windows'
    route         = $Route
    status        = $Status
    packageSource = 'Microsoft Store'
    packageId     = $script:OfficialStoreId
    recovery      = @(
      'Review and revoke ChatGPT permissions and connectors in the current product controls.',
      'Use Windows Settings > Apps only if the device owner approves uninstalling the app.',
      'Do not delete local project files or customer data as part of recovery.'
    )
  }
  [IO.File]::WriteAllText($path, ($receipt | ConvertTo-Json -Depth 4), [Text.UTF8Encoding]::new($false))
  return $path
}

if (-not $IsWindows -and $PSVersionTable.PSEdition -ne 'Desktop') {
  Write-Error 'This entry point is Windows-only. Use installer/install.sh on macOS.'
  exit 2
}

Write-Host 'Engine AI ChatGPT Desktop install route'
Write-Host 'Official source: Microsoft Store package 9PLM9XGG6VKS'

if (Test-ExistingChatGPTDesktop) {
  Write-Host ''
  Write-Host 'Existing ChatGPT Desktop detected. No reinstall or configuration change was made.'
  Write-Host 'Continue with the existing-install audit in docs/operator-runbook.md.'
  exit 0
}

$commandPreview = 'winget install --id 9PLM9XGG6VKS --source msstore --exact --accept-source-agreements --accept-package-agreements --disable-interactivity'

if ($DryRun) {
  Write-Host ''
  Write-Host 'Dry run only. The approved command would be:'
  Write-Host $commandPreview
  exit 0
}

if (-not $ApprovedInstall) {
  Write-Host ''
  Write-Host 'STOP: ChatGPT Desktop is not installed.'
  Write-Host 'The device owner or IT administrator must approve the named install first.'
  Write-Host 'After approval, rerun with -ApprovedInstall. No change was made.'
  exit 3
}

if (-not (Get-Command winget -ErrorAction SilentlyContinue)) {
  Write-Error 'Windows Package Manager is unavailable. Use the official download page or restore App Installer; do not use an unverified mirror.'
  exit 4
}

Write-Host ''
Write-Host 'Approval flag received. Installing the official Microsoft Store package...'
& winget install --id $script:OfficialStoreId --source msstore --exact --accept-source-agreements --accept-package-agreements --disable-interactivity
if ($LASTEXITCODE -ne 0) {
  Write-Error "winget returned exit code $LASTEXITCODE. Stop and review the first error; do not rerun blindly."
  exit $LASTEXITCODE
}

$receiptPath = Write-InstallReceipt -Status 'installed' -Route 'fresh' -Destination $OutputDirectory
Write-Host ''
Write-Host 'Install command completed.'
Write-Host "Recovery receipt: $receiptPath"
Write-Host 'Next: open ChatGPT manually, let the customer sign in, verify account/workspace, and keep Ask for approval enabled.'
Write-Host 'Completion is not proven until the operator runbook handover checks pass.'
