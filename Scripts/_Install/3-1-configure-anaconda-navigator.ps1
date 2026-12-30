#Requires -Version 5.1
<#
.SYNOPSIS
    Register conda with cmd.exe and PowerShell, then create the colibri conda
    environment and install its packages.

.DESCRIPTION
    Locates conda.exe, runs 'conda init' for cmd.exe and PowerShell, creates the
    -EnvName environment, installs the Colibri repo into it (editable) and the
    extra pip packages. Base is untouched. All checks are read-only and run
    before a single confirmation prompt.

.PARAMETER DevBasePath
    Root dev folder, used to find Servers\Colibri\repo. Prompted if omitted.

.PARAMETER EnvName
    Conda environment name. Default: colibri.

.PARAMETER PythonVersion
    Python version for a new environment. Default: 3.11.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\3-1-configure-anaconda-navigator.ps1
    .\3-1-configure-anaconda-navigator.ps1 -DevBasePath F:\Dev -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-28
    Changes:        1.2.0 Standard header and include 1.2.0. Uses the library's
                          functions; guards the environment path lookup.
    Test script:    None yet
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$DevBasePath,
    [string]$EnvName = 'colibri',
    [string]$PythonVersion = '3.11',
    [switch]$Quiet
)

if ($Quiet) {
    $PSDefaultParameterValues = @{ 'LogInfo:Quiet' = $true }
    $ProgressPreference = 'SilentlyContinue'
}

#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.2.0
$includeDir = if ($env:CSDEV_INCLUDE) { $env:CSDEV_INCLUDE } else { Join-Path $PSScriptRoot '..\_Include' }
$includePath = Join-Path $includeDir 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $includePath)) {
    Write-Error "CsLib.All-Modules.ps1 not found: $includePath"
    exit 1
}
# The caller's -WhatIf must not suppress log reset or alias creation while loading
$savedWhatIf = $WhatIfPreference
$WhatIfPreference = $false
. $includePath
$WhatIfPreference = $savedWhatIf
LogInfo "Loaded: $includePath" -ForegroundColor Green
LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path -Path $PSCommandPath -Leaf
$exitCode = 0
$RequiredPipPackages = 'huggingface_hub', 'hf_transfer'
$CmdKey = 'HKCU:\Software\Microsoft\Command Processor'

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Find-AnacondaLocation {
    $roots = @('HKCU:', 'HKLM:' | ForEach-Object { "$_\Software\Microsoft\Windows\CurrentVersion\Uninstall\*" })
    $roots += 'HKLM:\Software\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall\*'
    $match = Get-ItemProperty -Path $roots -ErrorAction SilentlyContinue |
        Where-Object { $_.DisplayName -match 'Anaconda|Miniconda' -and $_.InstallLocation } |
        Select-Object -First 1
    if ($match) { return $match.InstallLocation }

    $candidates = "$env:USERPROFILE\anaconda3", "$env:USERPROFILE\miniconda3",
        "$env:LOCALAPPDATA\anaconda3", "$env:LOCALAPPDATA\miniconda3",
        'C:\ProgramData\anaconda3', 'C:\ProgramData\miniconda3',
        'C:\Anaconda3', 'C:\Miniconda3', 'D:\anaconda3', 'F:\anaconda3'
    foreach ($base in $candidates) {
        if (Test-Path (Join-Path $base 'Scripts\conda.exe')) { return $base }
    }
    return $null
}

function Find-PythonOnStaticPath {
    $scopes = @{
        User   = 'HKCU:\Environment'
        System = 'HKLM:\SYSTEM\CurrentControlSet\Control\Session Manager\Environment'
    }
    foreach ($scope in $scopes.Keys) {
        $value = (Get-ItemProperty -Path $scopes[$scope] -Name Path -ErrorAction SilentlyContinue).Path
        foreach ($dir in ($value -split ';' | Where-Object { $_ })) {
            foreach ($exe in 'python.exe', 'python3.exe') {
                $candidate = Join-Path $dir $exe
                if (Test-Path $candidate) { "[$scope] $candidate" }
            }
        }
    }
}

function Test-CmdHook {
    (Get-ItemProperty -Path $CmdKey -Name AutoRun -ErrorAction SilentlyContinue).AutoRun -match 'conda'
}

function Test-ProfileHook {
    # conda init powershell writes to CurrentUserAllHosts
    $path = $PROFILE.CurrentUserAllHosts
    (Test-Path $path) -and ((Get-Content $path -Raw) -match 'conda initialize')
}

function Get-CondaEnvLine {
    & $CondaExe env list | Select-String -Pattern "^\s*$([regex]::Escape($EnvName))\s" | Select-Object -First 1
}

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    # --- Pre-flight (read-only) ---
    if (-not $DevBasePath) {
        $entered = Read-Host 'Enter the development base path [C:\Dev]'
        $DevBasePath = if ([string]::IsNullOrWhiteSpace($entered)) { 'C:\Dev' } else { $entered }
    }

    $location = Find-AnacondaLocation
    if (-not $location) {
        $location = Read-Host 'Anaconda not found. Enter its install folder, or blank to abort'
        if (-not $location -or -not (Test-Path $location)) { throw 'No Anaconda/Miniconda install folder.' }
    }
    LogInfo "Anaconda/Miniconda: $location" -ForegroundColor Green

    foreach ($item in @(Find-PythonOnStaticPath)) { LogWarning "Python on persisted PATH may shadow the env: $item" }

    $command = Get-Command conda.exe -ErrorAction SilentlyContinue
    $CondaExe = if ($command) { $command.Source } else { Join-Path $location 'Scripts\conda.exe' }
    if (-not (Test-Path $CondaExe)) { throw "conda.exe not found: $CondaExe" }
    LogInfo "conda: $CondaExe"

    $envExists = [bool](Get-CondaEnvLine)
    $search = & $CondaExe search "python=$PythonVersion" 2>&1
    $searchFound = ($LASTEXITCODE -eq 0) -and [bool]($search -match 'python')

    $repoPath = Join-Path $DevBasePath 'Servers\Colibri\repo'
    $repoExists = Test-Path $repoPath

    LogInfo '--- Summary of what will be done ---'
    LogInfo "  - conda init cmd.exe      (already applied: $(Test-CmdHook))"
    LogInfo "  - conda init powershell   (already applied: $(Test-ProfileHook))"
    if ($envExists) { LogInfo "  - Environment '$EnvName' exists: you will be asked to reuse or recreate" }
    else { LogInfo "  - Create environment '$EnvName' with Python $PythonVersion" }
    if ($repoExists) { LogInfo "  - pip install -e $repoPath" }
    else { LogWarning "  - Colibri repo not found at ${repoPath}: pip install -e will be skipped" }
    foreach ($package in $RequiredPipPackages) { LogInfo "  - pip install $package" }
    if (-not $searchFound) { LogWarning "  - Python $PythonVersion not confirmed available from your channels" }

    if ($WhatIfPreference) { LogInfo 'WhatIf: no changes made.'; return }
    if ((Read-Host 'Proceed with the above changes? [Y/n]') -match '^n') { LogWarning 'Aborted by user.'; return }
    if (-not $searchFound -and (Read-Host "Attempt 'conda create' anyway? [y/N]") -notmatch '^y') {
        LogWarning 'Aborted.'
        return
    }

    # --- Changes ---
    & $CondaExe init cmd.exe
    & $CondaExe init powershell
    if (-not (Test-CmdHook)) { LogWarning 'cmd.exe AutoRun hook not found.' }
    if (-not (Test-ProfileHook)) { LogWarning "conda block not found in $($PROFILE.CurrentUserAllHosts)." }

    if ($envExists -and (Read-Host "Recreate '$EnvName' from scratch? [y/N]") -match '^y') {
        & $CondaExe env remove -n $EnvName -y
        if ($LASTEXITCODE -ne 0) { throw "Failed to remove '$EnvName' (exit code $LASTEXITCODE)." }
        $envExists = $false
    }
    if (-not $envExists) {
        & $CondaExe create -n $EnvName "python=$PythonVersion" -y
        if ($LASTEXITCODE -ne 0) { throw "conda create failed (exit code $LASTEXITCODE)." }
    }

    if ($repoExists) {
        & $CondaExe run -n $EnvName --no-capture-output pip install -e $repoPath
        if ($LASTEXITCODE -ne 0) { LogWarning "pip install -e $repoPath failed (exit code $LASTEXITCODE)." }
    }
    foreach ($package in $RequiredPipPackages) {
        & $CondaExe run -n $EnvName --no-capture-output pip install $package
        if ($LASTEXITCODE -ne 0) { LogWarning "pip install $package failed (exit code $LASTEXITCODE)." }
    }

    # --- Verify ---
    LogInfo '--- Verification ---'
    $line = Get-CondaEnvLine
    if ($line -and $line.Line -match '^\S+\s+(?:\*\s+)?(.+)$') {
        $envPath = $Matches[1].Trim()
        LogInfo "Environment: $envPath" -ForegroundColor Green
        if ($repoExists -and -not (Get-ChildItem (Join-Path $envPath 'Scripts') -Filter 'coli*' -ErrorAction SilentlyContinue)) {
            LogWarning 'coli launcher not found.'
        }
    }
    else { LogWarning "'$EnvName' not found in conda env list." }

    $version = & $CondaExe run -n $EnvName --no-capture-output python --version 2>&1
    if ($version -match [regex]::Escape($PythonVersion)) { LogInfo "python: $version" -ForegroundColor Green }
    else { LogWarning "Expected Python $PythonVersion, got: $version" }

    foreach ($package in $RequiredPipPackages) {
        & $CondaExe run -n $EnvName --no-capture-output pip show $package 2>&1 | Out-Null
        if ($LASTEXITCODE -ne 0) { LogWarning "$package is not installed." }
    }

    LogInfo "Done. Reopen shells, then 'conda activate $EnvName'."
    LogInfo "=== Completed ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode"
    if ($Host.Name -eq 'ConsoleHost') { $null = Read-Host 'Press Enter to close' }
    exit $exitCode
}

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
