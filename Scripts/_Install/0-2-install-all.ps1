#Requires -Version 5.1
<#
.SYNOPSIS
    Run the CsDev install chain in order.

.DESCRIPTION
    Runs 1-0a-set-environment, 1-0c-install-pre-requisites and 1-0d-clone-repos
    (which offers to run 2-1-create-dev-structure). Each runs in its own
    PowerShell process. A failure in 1-0c is reported and the chain continues.
    1-0c is skipped with -WhatIf. The Dev base path is taken from this script's
    location (<Base>\_Config\Scripts\_Install).

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\0-2-install-all.ps1
    .\0-2-install-all.ps1 -WhatIf

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-12-27
    Last Modified:  2026-12-28
    Changes:        1.1.0 Passes the base path to 1-0a and 1-0d. Machine PATH first.
                    1.0.0 Initial version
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
$hostExe = (Get-Process -Id $PID).Path
if ([IO.Path]::GetFileName($hostExe) -notmatch '^(pwsh|powershell)\.exe$') { $hostExe = 'powershell.exe' }

# <Base>\_Config\Scripts\_Install -> <Base>
$basePath = Split-Path (Split-Path (Split-Path $PSScriptRoot -Parent) -Parent) -Parent

$steps = @(
    @{ Script = '1-0a-set-environment.ps1';        Fatal = $true;  WhatIf = $true;  Args = @('-BasePath', $basePath) }
    @{ Script = '1-0c-install-pre-requisites.ps1'; Fatal = $false; WhatIf = $false; Args = @() }
    @{ Script = '1-0d-clone-repos.ps1';            Fatal = $true;  WhatIf = $true;  Args = @('-DevBasePath', $basePath) }
)

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Update-ProcessEnvironment {
    # Pick up variables and PATH entries written by the previous step
    $user = [Environment]::GetEnvironmentVariables('User')
    foreach ($name in $user.Keys) {
        if ($name -like 'CSDEV_*') { [Environment]::SetEnvironmentVariable($name, $user[$name], 'Process') }
    }
    $env:Path = @(
        [Environment]::GetEnvironmentVariable('Path', 'Machine')
        [Environment]::GetEnvironmentVariable('Path', 'User')
    ) -join ';'
}

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogInfo "Base path: $basePath"

    # Stops a copy run from elsewhere (e.g. Temp) from repointing the environment
    if (-not (Test-Path -LiteralPath (Join-Path $basePath '_Config\Scripts\_Include\CsLib.All-Modules.ps1'))) {
        throw "Not an installed location: $PSScriptRoot"
    }

    foreach ($step in $steps) {
        $path = Join-Path $PSScriptRoot $step.Script
        if (-not (Test-Path -LiteralPath $path)) { throw "Missing: $path" }

        $arguments = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $path) + $step.Args
        if ($WhatIfPreference) {
            if (-not $step.WhatIf) { LogInfo "WhatIf: skipping $($step.Script)"; continue }
            $arguments += '-WhatIf'
        }

        LogInfo "--- $($step.Script) ---" -ForegroundColor Cyan
        & $hostExe @arguments
        $code = $LASTEXITCODE

        if ($code -ne 0) {
            if ($step.Fatal) { throw "$($step.Script) failed (exit code $code)." }
            LogWarning "$($step.Script) reported problems (exit code $code). Continuing."
            $exitCode = 1
        }
        Update-ProcessEnvironment
    }

    LogInfo "=== Install chain finished ===" -ForegroundColor Green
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
