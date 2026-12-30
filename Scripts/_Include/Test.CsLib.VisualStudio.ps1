#Requires -Version 5.1
<#
.SYNOPSIS
    Test Visual Studio helper functions

.DESCRIPTION
    TODO Perform some tests for the library functions defined in CsLib.VisualStudio.ps1

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\Test.CsLib.VisualStudio.ps1
    .\Test.CsLib.VisualStudio.ps1 -Quiet

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-12-28
    Last Modified:  2026-12-28
    Changes:        1.0.0 Initial version
    Test script:    Test.CsLib.VisualStudio.ps1#>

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

    $requiredPath = 'C:\Dev\Temp'
    if (-not (Test-Path -LiteralPath $requiredPath)) { throw "Missing: $requiredPath" }

    LogInfo "Elevated: $(Test-IsAdmin)"

    if ( Test-VisualStudioCpp) {
        LogInfo "Visual Studio C++ environment is correctly configured."
    }
    else {
        LogWarning "Visual Studio C++ environment is not correctly configured."
    }
    
    LogInfo "=== Test.CsLib.VisualStudio.ps1 Completed Successfully ===" -ForegroundColor Green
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
