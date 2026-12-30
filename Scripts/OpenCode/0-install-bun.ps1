#requires -Version 5.1

$ErrorActionPreference = "Stop"

Write-Host "Bun Install / Update" -ForegroundColor Cyan
Write-Host ""

$BunBin = Join-Path $env:USERPROFILE ".bun\bin"
$BunExe = Join-Path $BunBin "bun.exe"

# ============================================================================
# Install or update Bun
# ============================================================================

if (Test-Path -LiteralPath $BunExe -PathType Leaf) {

    Write-Host "Existing Bun installation found:"
    Write-Host "  $BunExe"
    Write-Host ""

    Write-Host "Current version:"
    & $BunExe --version

    Write-Host ""
    Write-Host "Updating Bun..." -ForegroundColor Cyan

    & $BunExe upgrade

    if ($LASTEXITCODE -ne 0) {
        throw "Bun upgrade failed with exit code $LASTEXITCODE."
    }
}
else {

    Write-Host "Bun not found in the standard user location."
    Write-Host "Installing Bun..." -ForegroundColor Cyan

    $InstallScript = Invoke-RestMethod -Uri "https://bun.sh/install.ps1"

    Invoke-Expression $InstallScript
}

# ============================================================================
# Verify Bun installation
# ============================================================================

if (-not (Test-Path -LiteralPath $BunExe -PathType Leaf)) {
    throw "Bun installation failed. bun.exe was not found at: $BunExe"
}

# ============================================================================
# Ensure Bun is in the persistent User PATH
# ============================================================================

Write-Host ""
Write-Host "Checking User PATH..." -ForegroundColor Cyan

$UserPath = [Environment]::GetEnvironmentVariable(
    "Path",
    [EnvironmentVariableTarget]::User
)

if ([string]::IsNullOrWhiteSpace($UserPath)) {
    $UserPathEntries = @()
}
else {
    $UserPathEntries = @(
        $UserPath.Split(";") |
            ForEach-Object { $_.Trim() } |
            Where-Object { $_ -ne "" }
    )
}

$BunPathExists = $false

foreach ($Entry in $UserPathEntries) {

    $ExpandedEntry = [Environment]::ExpandEnvironmentVariables($Entry)

    if ($ExpandedEntry.TrimEnd("\") -ieq $BunBin.TrimEnd("\")) {
        $BunPathExists = $true
        break
    }
}

if (-not $BunPathExists) {

    Write-Host "Adding Bun to User PATH:"
    Write-Host "  $BunBin"

    $NewUserPathEntries = @($UserPathEntries) + $BunBin
    $NewUserPath = $NewUserPathEntries -join ";"

    [Environment]::SetEnvironmentVariable(
        "Path",
        $NewUserPath,
        [EnvironmentVariableTarget]::User
    )

    Write-Host "User PATH updated." -ForegroundColor Green
}
else {
    Write-Host "Bun is already present in User PATH." -ForegroundColor Green
}

# ============================================================================
# Ensure current PowerShell session can find Bun
# ============================================================================

$CurrentPathEntries = @($env:Path.Split(";"))
$CurrentPathHasBun = $false

foreach ($Entry in $CurrentPathEntries) {

    $ExpandedEntry = [Environment]::ExpandEnvironmentVariables($Entry)

    if ($ExpandedEntry.TrimEnd("\") -ieq $BunBin.TrimEnd("\")) {
        $CurrentPathHasBun = $true
        break
    }
}

if (-not $CurrentPathHasBun) {
    $env:Path = "$BunBin;$env:Path"
}

# =================================================

Write-Host ""
Write-Host "Verifying Bun..." -ForegroundColor Cyan

$BunCommand = Get-Command bun -ErrorAction SilentlyContinue
$BunxCommand = Get-Command bunx -ErrorAction SilentlyContinue

if (-not $BunCommand) {
    throw "bun cannot be resolved through PATH."
}

if (-not $BunxCommand) {
    throw "bunx cannot be resolved through PATH."
}

Write-Host ""
Write-Host "Bun version:"
bun --version

Write-Host ""
Write-Host "Bun:"
Write-Host "  $($BunCommand.Source)"

Write-Host "Bunx:"
Write-Host "  $($BunxCommand.Source)"

Write-Host ""
Write-Host "Bun installation/update complete." -ForegroundColor Green