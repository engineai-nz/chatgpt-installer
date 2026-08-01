<#
.SYNOPSIS
  Engine AI ChatGPT machine assessment for Windows.

.DESCRIPTION
  Runs read-only checks and writes one redacted JSON report. It never reads
  customer documents, browser history, ChatGPT data, account data, credentials,
  environment-variable values, or configuration-file contents.

  The only write is the report directory. Use -NoWrite for console-only use.

.EXAMPLE
  .\assess.ps1

.EXAMPLE
  & ([scriptblock]::Create((irm https://raw.githubusercontent.com/engineai-nz/chatgpt-installer/main/installer/assess.ps1)))
#>

param(
  [string] $OutputDirectory = '',
  [switch] $NoWrite
)

$ErrorActionPreference = 'Stop'
$script:ToolVersion = '0.1.0'

function New-AssessmentFinding {
  param(
    [Parameter(Mandatory)] [string] $Id,
    [Parameter(Mandatory)] [ValidateSet('pass', 'warn', 'block', 'info')] [string] $Status,
    [Parameter(Mandatory)] [string] $Message,
    [AllowNull()] [string] $Remediation = $null
  )

  [pscustomobject][ordered]@{
    id          = $Id
    status      = $Status
    message     = $Message
    remediation = $Remediation
  }
}

function Test-ChatGPTDesktopInstalled {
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

  $shortcutRoots = @(
    (Join-Path $env:APPDATA 'Microsoft\Windows\Start Menu\Programs'),
    (Join-Path $env:ProgramData 'Microsoft\Windows\Start Menu\Programs')
  )
  foreach ($root in $shortcutRoots) {
    try {
      if (Test-Path $root) {
        $shortcut = Get-ChildItem -Path $root -Filter '*ChatGPT*.lnk' -Recurse -ErrorAction SilentlyContinue |
          Select-Object -First 1
        if ($shortcut) { return $true }
      }
    } catch { }
  }

  return $false
}

function Test-ChromeInstalled {
  if ($env:ENGINEAI_TEST_CHROME_STATE) {
    return $env:ENGINEAI_TEST_CHROME_STATE -eq 'present'
  }

  $paths = @()
  foreach ($root in @($env:ProgramFiles, ${env:ProgramFiles(x86)}, $env:LOCALAPPDATA)) {
    if ($root) { $paths += Join-Path $root 'Google\Chrome\Application\chrome.exe' }
  }
  return [bool]($paths | Where-Object { $_ -and (Test-Path $_) } | Select-Object -First 1)
}

function Test-ManagedDevice {
  if ($env:ENGINEAI_TEST_MANAGED_STATE) {
    return $env:ENGINEAI_TEST_MANAGED_STATE -eq 'managed'
  }

  $domainJoined = $false
  try {
    $system = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    $domainJoined = [bool]$system.PartOfDomain
  } catch { }

  $mdmEnrolled = $false
  try {
    $enrollments = Get-ChildItem 'HKLM:\SOFTWARE\Microsoft\Enrollments' -ErrorAction Stop
    foreach ($enrollment in $enrollments) {
      $properties = Get-ItemProperty $enrollment.PSPath -ErrorAction SilentlyContinue
      if ($properties.ProviderID -and $properties.ProviderID -notin @('Deploy Authority', 'Cloud Authority', 'Local Authority')) {
        $mdmEnrolled = $true
        break
      }
    }
  } catch { }

  return $domainJoined -or $mdmEnrolled
}

function Get-InstallReadinessFindings {
  $findings = @()

  $os = $null
  try { $os = Get-CimInstance Win32_OperatingSystem -ErrorAction Stop } catch { }
  $build = [Environment]::OSVersion.Version.Build
  $caption = if ($os -and $os.Caption) { ($os.Caption -replace 'Microsoft ', '') } else { 'Windows' }
  $findings += New-AssessmentFinding -Id 'machine.os' -Status 'info' `
    -Message "$caption build $build. Confirm current product requirements before install."

  $architecture = [Runtime.InteropServices.RuntimeInformation]::OSArchitecture.ToString().ToLowerInvariant()
  $architectureStatus = if ($architecture -in @('x64', 'arm64')) { 'pass' } else { 'block' }
  $findings += New-AssessmentFinding -Id 'machine.architecture' -Status $architectureStatus `
    -Message "Architecture: $architecture." `
    -Remediation $(if ($architectureStatus -eq 'block') { 'Use ChatGPT on the web or confirm a supported desktop build with the customer IT administrator.' } else { $null })

  $memoryGb = 0
  try {
    $computer = Get-CimInstance Win32_ComputerSystem -ErrorAction Stop
    $memoryGb = [math]::Round($computer.TotalPhysicalMemory / 1GB, 1)
  } catch { }
  $memoryStatus = if ($memoryGb -ge 8) { 'pass' } elseif ($memoryGb -gt 0) { 'warn' } else { 'info' }
  $findings += New-AssessmentFinding -Id 'machine.memory' -Status $memoryStatus `
    -Message $(if ($memoryGb -gt 0) { "$memoryGb GB RAM. Engine AI's onboarding floor is 8 GB." } else { 'Memory could not be determined.' }) `
    -Remediation $(if ($memoryStatus -eq 'warn') { 'Prefer web-only onboarding or expect constrained local performance.' } else { $null })

  $freeGb = 0
  try {
    $systemDrive = $env:SystemDrive.TrimEnd(':')
    $drive = Get-PSDrive -Name $systemDrive -ErrorAction Stop
    $freeGb = [math]::Round($drive.Free / 1GB, 1)
  } catch { }
  $diskStatus = if ($freeGb -ge 10) { 'pass' } elseif ($freeGb -gt 0) { 'warn' } else { 'info' }
  $findings += New-AssessmentFinding -Id 'machine.disk' -Status $diskStatus `
    -Message $(if ($freeGb -gt 0) { "$freeGb GB free on the system drive. Engine AI's onboarding floor is 10 GB." } else { 'Free disk space could not be determined.' }) `
    -Remediation $(if ($diskStatus -eq 'warn') { 'Free at least 10 GB before installing local software.' } else { $null })

  $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
  $principal = [Security.Principal.WindowsPrincipal]$identity
  $isAdmin = $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
  $findings += New-AssessmentFinding -Id 'machine.admin-session' -Status $(if ($isAdmin) { 'pass' } else { 'info' }) `
    -Message $(if ($isAdmin) { 'The current PowerShell session is elevated.' } else { 'The current PowerShell session is not elevated. The customer or IT administrator may need to approve installation.' })

  $managed = Test-ManagedDevice
  $findings += New-AssessmentFinding -Id 'machine.management' -Status $(if ($managed) { 'block' } else { 'pass' }) `
    -Message $(if ($managed) { 'Device-management signals were detected. No organisation or account identifiers were recorded.' } else { 'No domain-join or MDM signal was detected by this assessment.' }) `
    -Remediation $(if ($managed) { 'Stop and obtain approval from the customer IT administrator.' } else { $null })

  $winget = [bool](Get-Command winget -ErrorAction SilentlyContinue)
  $findings += New-AssessmentFinding -Id 'machine.winget' -Status $(if ($winget) { 'pass' } else { 'warn' }) `
    -Message $(if ($winget) { 'Windows Package Manager is available.' } else { 'Windows Package Manager is not available.' }) `
    -Remediation $(if (-not $winget) { 'Use the official download route or restore Windows App Installer before a desktop install.' } else { $null })

  $chatgpt = Test-ChatGPTDesktopInstalled
  $findings += New-AssessmentFinding -Id 'product.chatgpt-desktop' -Status $(if ($chatgpt) { 'pass' } else { 'info' }) `
    -Message $(if ($chatgpt) { 'A current-user ChatGPT desktop package or shortcut was detected.' } else { 'ChatGPT Desktop was not detected for the current user.' })

  $chrome = Test-ChromeInstalled
  $findings += New-AssessmentFinding -Id 'browser.chrome' -Status $(if ($chrome) { 'pass' } else { 'info' }) `
    -Message $(if ($chrome) { 'Google Chrome is installed.' } else { 'Google Chrome was not detected. It is optional unless the approved workflow needs the customer Chrome profile.' })

  [pscustomobject]@{
    findings = $findings
    managed  = $managed
    winget   = $winget
    chatgpt  = $chatgpt
  }
}

function Invoke-ChatGPTAssessment {
  param(
    [string] $Destination = '',
    [switch] $SkipWrite
  )

  $result = Get-InstallReadinessFindings
  $blockCount = @($result.findings | Where-Object { $_.status -eq 'block' }).Count
  $warnCount = @($result.findings | Where-Object { $_.status -eq 'warn' }).Count

  $verdict = if ($blockCount -gt 0) { 'blocked' } elseif ($warnCount -gt 0) { 'needs-attention' } else { 'ready' }
  $route = if ($result.managed) { 'managed-review' } elseif ($result.chatgpt) { 'existing' } elseif ($result.winget) { 'fresh' } else { 'web-only' }

  $report = [pscustomobject][ordered]@{
    schemaVersion       = '1.0'
    toolVersion         = $script:ToolVersion
    generatedAt         = (Get-Date).ToUniversalTime().ToString('o')
    platform            = 'windows'
    verdict             = $verdict
    routeRecommendation = $route
    findings            = $result.findings
  }

  Write-Host ''
  Write-Host 'Engine AI ChatGPT assessment'
  Write-Host "Verdict: $verdict"
  Write-Host "Recommended route: $route"
  Write-Host ''
  foreach ($finding in $report.findings) {
    Write-Host ("[{0}] {1}" -f $finding.status.ToUpperInvariant(), $finding.message)
  }

  if (-not $SkipWrite) {
    if (-not $Destination) {
      $Destination = Join-Path $HOME '.engineai-chatgpt-installer\assess'
    }
    [IO.Directory]::CreateDirectory($Destination) | Out-Null
    $timestamp = (Get-Date).ToUniversalTime().ToString('yyyyMMddTHHmmssZ')
    $path = Join-Path $Destination "assessment-$timestamp.json"
    $json = $report | ConvertTo-Json -Depth 6
    [IO.File]::WriteAllText($path, $json, [Text.UTF8Encoding]::new($false))
    Write-Host ''
    Write-Host "Redacted report: $path"
  }

  return $report
}

if ($env:ENGINEAI_ASSESS_LIB_ONLY -ne '1') {
  Invoke-ChatGPTAssessment -Destination $OutputDirectory -SkipWrite:$NoWrite | Out-Null
}
