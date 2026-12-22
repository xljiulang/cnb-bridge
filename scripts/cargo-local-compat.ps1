$ErrorActionPreference = "Stop"
$inputArguments = @($args)
$localLibraryPath = $null
$remainingArguments = [System.Collections.Generic.List[string]]::new()
for ($index = 0; $index -lt $inputArguments.Count; $index++) {
  $argument = [string]$inputArguments[$index]
  if ($argument -eq "-LibraryPath") {
    if ($index + 1 -ge $inputArguments.Count) {
      throw "-LibraryPath requires a directory"
    }
    $localLibraryPath = [string]$inputArguments[$index + 1]
    $index += 1
    continue
  }
  $remainingArguments.Add($argument)
}

if ($remainingArguments.Count -eq 0) {
  throw "A Cargo command is required: build, check, clippy, metadata, or test"
}
$cargoCommand = $remainingArguments[0]
$supportedCommands = @("build", "check", "clippy", "metadata", "test")
if ($cargoCommand -notin $supportedCommands) {
  throw "Unsupported Cargo command '$cargoCommand'"
}
$cargoArguments = [string[]]@()
if ($remainingArguments.Count -gt 1) {
  $cargoArguments = $remainingArguments[1..($remainingArguments.Count - 1)]
}

$repoRoot = Split-Path -Parent $PSScriptRoot
if (-not $localLibraryPath) {
  $localLibraryPath = Join-Path (Split-Path -Parent $repoRoot) "openai-compat"
}

$libraryRoot = (Resolve-Path -LiteralPath $localLibraryPath).Path
$manifestPath = Join-Path $libraryRoot "Cargo.toml"
if (-not (Test-Path -LiteralPath $manifestPath -PathType Leaf)) {
  throw "Local openai-compat manifest does not exist: $manifestPath"
}

$manifest = Get-Content -LiteralPath $manifestPath -Raw
$nameMatch = [regex]::Match($manifest, '(?m)^name\s*=\s*"([^"]+)"')
if (-not $nameMatch.Success -or $nameMatch.Groups[1].Value -ne "openai-compat") {
  throw "Local dependency is not the openai-compat crate: $manifestPath"
}

$escapedPath = $libraryRoot.Replace("\", "/").Replace('"', '\"')
$pathsOverride = 'paths=["' + $escapedPath + '"]'

Push-Location $repoRoot
try {
  & cargo --config $pathsOverride $cargoCommand --locked @cargoArguments
  $exitCode = $LASTEXITCODE
}
finally {
  Pop-Location
}

exit $exitCode
