#Requires -Version 5.1
<#
.SYNOPSIS
    Initial setup for OmniRoute (npm global package).

.DESCRIPTION
    1. Verifies node and npm.
    2. Sets npm's allow-scripts allowlist (npm 12+ blocks native postinstall
       scripts by default).
    3. Installs/updates omniroute globally.
    4. Reports packages npm still blocked so the allowlist can be extended.
    When running OmniRoute from source later, step 2 still applies.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\Install-OmniRoute.ps1
    .\Install-OmniRoute.ps1 -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-28
    Changes:        1.2.0 Standard header and include 1.2.0 (_Include path).
                          Removed unused -DevBasePath.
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

# Known native/build-script dependencies (Sep 2026). Add any that npm reports blocked.
$RequiredAllowScripts = 'omniroute', 'pnpm', 'esbuild', 'keytar', 'koffi', 'onnxruntime-node',
    'protobufjs', 'tls-client-node', 'sharp', '@parcel/watcher', '@swc/core'
$desiredValue = $RequiredAllowScripts -join ','

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    foreach ($tool in 'node', 'npm') {
        if (-not (Test-CommandAvailable $tool)) { throw "$tool not found on PATH. Run Check-NodeSetup.ps1 first." }
    }
    LogInfo "Node.js: $(node -v)  npm: $(npm -v)"

    $currentValue = npm config get allow-scripts --location=user 2>$null
    if ($currentValue -eq $desiredValue) {
        LogInfo 'npm allow-scripts already correct.'
    }
    elseif ($PSCmdlet.ShouldProcess('npm user config', "allow-scripts=$desiredValue")) {
        npm config set "allow-scripts=$desiredValue" --location=user
    }

    if (-not $PSCmdlet.ShouldProcess('omniroute', 'npm install -g')) { return }
    $npmOutput = & npm install -g omniroute "--allow-scripts=$desiredValue" 2>&1
    $npmExit = $LASTEXITCODE
    $npmOutput | ForEach-Object { LogInfo "$_" }

    $blocked = $npmOutput | Select-String -Pattern '^npm warn install-scripts\s+(@?\S+?)@\S+\s*\(' |
        ForEach-Object { $_.Matches[0].Groups[1].Value } | Select-Object -Unique
    if ($blocked) {
        LogWarning "npm blocked scripts for: $($blocked -join ', '). Add to `$RequiredAllowScripts and re-run."
    }

    if ($npmExit -ne 0) { throw "npm install failed (exit code $npmExit)." }
    if (-not (Test-CommandAvailable 'omniroute')) { throw 'omniroute not found after install.' }
    LogInfo "Run 'omniroute doctor --no-liveness' to verify, or Start-OmniRoute.ps1 to launch."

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
