# Start-OmniRoute.ps1
# Diagnostic launcher for OmniRoute - use as the target of a desktop shortcut instead of
# calling powershell.exe -Command "omniroute" directly.
<#
.SYNOPSIS
    Start OmniRoute Server with OmniRoute settings

.DESCRIPTION
    Start-OmniRoute-Server.ps1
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
    .\Start-OmniRoute-Server.ps1
    .\Start-OmniRoute-Server.ps1 -DevBasePath F:\Dev
    .\Start-OmniRoute-Server.ps1 -WhatIf

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-09-01
    Last Modified:  2026-11-25
    Changes:        Ready for test

#>

[CmdletBinding()]
param(
    [string]$DevBasePath,
    [switch]$Quiet,
    [switch]$WhatIf
)

#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.1.0
    $includeLoaded = $false    
    $includePath = Join-Path $env:CSDEV_INCLUDE "CsLib.All-Modules.ps1"
    if (Test-Path -LiteralPath $includePath) {
        . $includePath
        LogInfo "Loaded: $includePath" -ForegroundColor Green
        $includeLoaded = $true
    }
    if (-not $includeLoaded) {
        Write-Error "CsLib.All-Modules.ps1 not found. Searched:`n$includePath"
        exit 1
    }
    LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

LogInfo "Starting OmniRoute launcher"

if (-not (Test-CommandAvailable "omniroute")) {
    LogError "'omniroute' not found on PATH."
    LogError "If you reinstalled Node.js or the omniroute npm package since you last logged in/rebooted,"
    LogError "your PATH may be stale in this Explorer session. Log off/on (or reboot) and try again."
    LogError "Otherwise, reinstall with: npm install -g omniroute"
    Pause "OmniRoute not found - see log for details"
    exit 1
}

LogInfo "omniroute found on PATH, running diagnostics..."
#Invoke-NativeCommand { omniroute doctor --no-liveness }

LogInfo "Applying OmniRoute updates..."
omniroute update --apply

$env:API_PORT=20129
#$env:API_HOST="192.168.250.1"
$env:DASHBOARD_PORT=20128

LogInfo "Launching OmniRoute..."
omniroute serve --daemon
