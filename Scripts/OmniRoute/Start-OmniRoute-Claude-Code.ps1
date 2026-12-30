<#
.SYNOPSIS
    Start Claude Code with OmniRoute settings

.DESCRIPTION
    Start-Claude-Code.ps1
    Diagnostic launcher for OmniRoute - use as the target of a desktop shortcut instead of
   calling powershell.exe -Command "omniroute" directly.

.PARAMETER DevBasePath
    Root dev folder. Default: C:\Dev. Use F:\Dev on the ASUS/server, or wherever
    DEVDRIVE resolves on this machine.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done without making changes.

.EXAMPLE
    .\Start-OmniRoute-Claude-Code.ps1
    .\Start-OmniRoute-Claude-Code.ps1 -DevBasePath F:\Dev
    .\Start-OmniRoute-Claude-Code.ps1 -WhatIf

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-09-01
    Last Modified:  2026-10-05
    Changes:        Ready for test

#>

[CmdletBinding()]
param(
    [string]$DevBasePath,
    [switch]$Quiet,
    [switch]$WhatIf
)

#-------------------------------------------------------------------------------
# Standard Script Library Include Version 1.0.1
#-------------------------------------------------------------------------------
$includePaths = @(
    (Join-Path $PSScriptRoot "~Include\common.ps1"),
    (Join-Path $PSScriptRoot "..\~Include\common.ps1"),
    (Join-Path $PSScriptRoot "..\..\~Include\common.ps1"),
    (Join-Path $PSScriptRoot "..\~Config\~Include\common.ps1")
)

$includeLoaded = $false
foreach ($includePath in $includePaths) {
    if (Test-Path $includePath) {
        . $includePath
        LogMessage "Loaded: $includePath" -ForegroundColor Green
        $includeLoaded = $true
        break
    }
}

if (-not $includeLoaded) {
    Write-Error "ERROR: common.ps1 library not found. Check include paths."
    exit 1
}

LogPaths

Pause "Press any key to continue..."

LogMessage "Starting OmniRoute launcher"

if (-not (Test-CommandAvailable "omniroute")) {
    LogError "'omniroute' not found on PATH."
    LogError "If you reinstalled Node.js or the omniroute npm package since you last logged in/rebooted,"
    LogError "your PATH may be stale in this Explorer session. Log off/on (or reboot) and try again."
    LogError "Otherwise, reinstall with: npm install -g omniroute"
    Pause "OmniRoute not found - see log for details"
    exit 1
}

LogMessage "omniroute found on PATH, running diagnostics..."
Invoke-NativeCommand { omniroute doctor }

LogMessage "Launching Claude Code..."
omniroute run claude
