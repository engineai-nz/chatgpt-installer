param(
  [Parameter(Mandatory)] [string] $RepositoryRoot
)

$ErrorActionPreference = 'Stop'
$assessPath = Join-Path $RepositoryRoot 'installer\assess.ps1'
$installPath = Join-Path $RepositoryRoot 'installer\install.ps1'

foreach ($path in @($assessPath, $installPath)) {
  $tokens = $null
  $errors = $null
  [Management.Automation.Language.Parser]::ParseFile($path, [ref]$tokens, [ref]$errors) | Out-Null
  if ($errors.Count -gt 0) {
    throw "PowerShell parse errors in $path`: $($errors -join '; ')"
  }
}

$env:ENGINEAI_ASSESS_LIB_ONLY = '1'
$env:ENGINEAI_TEST_APP_STATE = 'missing'
$env:ENGINEAI_TEST_CHROME_STATE = 'present'
$env:ENGINEAI_TEST_MANAGED_STATE = 'unmanaged'
. $assessPath
$assessment = Invoke-ChatGPTAssessment -SkipWrite
if ($assessment.schemaVersion -ne '1.0') { throw 'Assessment schema mismatch.' }
if ($assessment.platform -ne 'windows') { throw 'Assessment platform mismatch.' }
if ($assessment.routeRecommendation -notin @('fresh', 'web-only')) { throw "Unexpected route $($assessment.routeRecommendation)." }
if ($assessment.findings | Where-Object { $_.message -match '@|password=|sk-' }) { throw 'Forbidden pattern in assessment.' }

$powershell = Join-Path $PSHOME 'powershell.exe'
$installSource = Get-Content $installPath -Raw
if ($installSource -notmatch '9PLM9XGG6VKS') { throw 'Installer does not contain the official package ID.' }
if ($installSource -notmatch 'No reinstall or configuration change was made') { throw 'Installer does not state the existing-install preservation boundary.' }

$env:ENGINEAI_TEST_APP_STATE = 'missing'
$dryProcess = Start-Process -FilePath $powershell -ArgumentList @(
  '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', "& '$installPath' -DryRun"
) -Wait -PassThru -NoNewWindow
if ($dryProcess.ExitCode -ne 0) { throw "Windows dry run failed with $($dryProcess.ExitCode)." }

$env:ENGINEAI_TEST_APP_STATE = 'present'
$existingProcess = Start-Process -FilePath $powershell -ArgumentList @(
  '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', "& '$installPath'"
) -Wait -PassThru -NoNewWindow
if ($existingProcess.ExitCode -ne 0) { throw "Existing route failed with $($existingProcess.ExitCode)." }

$env:ENGINEAI_TEST_APP_STATE = 'missing'
$approvalProcess = Start-Process -FilePath $powershell -ArgumentList @(
  '-NoProfile', '-ExecutionPolicy', 'Bypass', '-Command', "& '$installPath'"
) -Wait -PassThru -NoNewWindow
if ($approvalProcess.ExitCode -eq 0) { throw 'Missing-approval route must return a non-zero exit code.' }

Write-Host 'Windows PowerShell parse and safe-route checks passed.'
