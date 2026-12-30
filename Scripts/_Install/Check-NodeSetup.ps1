#Requires -Version 5.1
<#
.SYNOPSIS
    Check Node.js, npm and pnpm for DeepSeek Harness setup, installing if missing.

.DESCRIPTION
    Installs Node.js LTS via winget if missing (needs elevation), verifies npm,
    and installs pnpm globally if missing.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\Check-NodeSetup.ps1
    .\Check-NodeSetup.ps1 -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-28
    Changes:        1.2.0 Standard header and include 1.2.0 (replaces common.ps1).
    Test script:    None yet
#>

[CmdletBinding(SupportsShouldProcess)]
param(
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

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    if (-not (Test-CommandAvailable 'node')) {
        LogWarning 'Node.js not found on PATH.'
        if (-not (Test-CommandAvailable 'winget')) {
            throw 'winget not available. Install Node.js from https://nodejs.org/ then re-run.'
        }
        if (-not $PSCmdlet.ShouldProcess('Node.js LTS', 'Install via winget')) { return }
        winget install --id OpenJS.NodeJS.LTS -e --accept-source-agreements --accept-package-agreements
        if (-not (Test-CommandAvailable 'node')) { throw 'Node.js not yet on PATH. Reopen PowerShell and re-run.' }
    }
    LogInfo "Node.js: $(node -v)"

    if (-not (Test-CommandAvailable 'npm')) { throw 'npm not found. Reinstall Node.js.' }
    LogInfo "npm: $(npm -v)"

    if (-not (Test-CommandAvailable 'pnpm')) {
        if (-not $PSCmdlet.ShouldProcess('pnpm', 'npm install -g')) { return }
        npm install -g pnpm
        if (-not (Test-CommandAvailable 'pnpm')) { throw 'pnpm not yet on PATH. Reopen PowerShell and re-run.' }
    }
    LogInfo "pnpm: $(pnpm -v)"

    LogInfo "=== Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode"
    exit $exitCode
}

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
