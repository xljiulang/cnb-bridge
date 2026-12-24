[CmdletBinding()]
param(
  [string]$ReleaseTag
)

$ErrorActionPreference = "Stop"

function Read-VersionMatch {
  param(
    [string]$Path,
    [string]$Pattern,
    [string]$Description
  )

  $content = Get-Content -LiteralPath $Path -Raw
  $match = [regex]::Match($content, $Pattern)
  if (-not $match.Success) {
    throw "$Description was not found in $Path"
  }
  return $match.Groups[1].Value
}

function Assert-Version {
  param(
    [string]$Description,
    [string]$Actual,
    [string]$Expected
  )

  if ($Actual -ne $Expected) {
    throw "$Description version $Actual does not match Cargo.toml $Expected"
  }
}

$version = Read-VersionMatch `
  -Path "Cargo.toml" `
  -Pattern '(?m)^version\s*=\s*"([^"]+)"' `
  -Description "Cargo.toml package version"

$desktopCargoVersion = Read-VersionMatch `
  -Path "src-tauri/Cargo.toml" `
  -Pattern '(?m)^version\s*=\s*"([^"]+)"' `
  -Description "Desktop Cargo package version"
Assert-Version "src-tauri/Cargo.toml" $desktopCargoVersion $version

$tauri = Get-Content -LiteralPath "src-tauri/tauri.conf.json" -Raw | ConvertFrom-Json
Assert-Version "src-tauri/tauri.conf.json" $tauri.version $version

$ui = Get-Content -LiteralPath "ui/package.json" -Raw | ConvertFrom-Json
Assert-Version "ui/package.json" $ui.version $version

$uiLock = Get-Content -LiteralPath "ui/package-lock.json" -Raw | ConvertFrom-Json -AsHashtable
Assert-Version "ui/package-lock.json" $uiLock["version"] $version
$uiLockPackage = $uiLock["packages"][""]
Assert-Version "ui/package-lock.json root package" $uiLockPackage["version"] $version

$installerVersion = Read-VersionMatch `
  -Path "installer/cnb-bridge.iss" `
  -Pattern '(?m)^\s*#define\s+MyAppVersion\s+"([^"]+)"' `
  -Description "Installer default version"
Assert-Version "installer/cnb-bridge.iss" $installerVersion $version

$agentVersion = Read-VersionMatch `
  -Path "templates/cnb-ai-bridge/agent/agent.mjs" `
  -Pattern '(?m)^export const AGENT_VERSION\s*=\s*"([^"]+)";' `
  -Description "Template agent version"
Assert-Version "templates/cnb-ai-bridge/agent/agent.mjs" $agentVersion $version

$templateMarker = Get-Content -LiteralPath "templates/cnb-ai-bridge/.cnb-ai-bridge/workspace.json" -Raw |
  ConvertFrom-Json
Assert-Version "templates/cnb-ai-bridge/.cnb-ai-bridge/workspace.json" $templateMarker.version $version

if ($ReleaseTag) {
  if ($ReleaseTag -notmatch '^v(0|[1-9]\d*)\.(0|[1-9]\d*)\.(0|[1-9]\d*)$') {
    throw "Release tag '$ReleaseTag' must use the format v<major>.<minor>.<patch>"
  }
  if ($ReleaseTag -ne "v$version") {
    throw "Release tag '$ReleaseTag' does not match application version v$version"
  }
}

Write-Output $version
