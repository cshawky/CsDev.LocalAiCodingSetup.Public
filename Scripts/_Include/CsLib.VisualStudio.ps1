#Requires -Version 5.1
<#
.SYNOPSIS
    Helper functions for Visual Studio related tasks

.DESCRIPTION
    Provides helper functions for managing Visual Studio installations and configurations.
    Does not modify system state directly; relies on CsLib.All-Modules for logging and environment handling.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\CsLib.VisualStudio.ps1
    .\CsLib.VisualStudio.ps1 -WhatIf
    .\CsLib.VisualStudio.ps1 -Quiet

.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-12-28
    Last Modified:  2026-12-28
    Changes:        1.0.0 Initial version
    Test script:    Test.CsLib.VisualStudio.ps1
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Quiet
)

if ($Quiet) {
    $PSDefaultParameterValues = @{ 'LogInfo:Quiet' = $true }
    $ProgressPreference = 'SilentlyContinue'
}

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path -Path $PSCommandPath -Leaf
$exitCode = 0

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Test-VisualStudioCpp {
    # Returns $true when VS Enterprise has MSVC x64 and a complete Windows SDK
    $vswhere = Join-Path ${env:ProgramFiles(x86)} 'Microsoft Visual Studio\Installer\vswhere.exe'
    if (-not (Test-Path -LiteralPath $vswhere)) {
        LogWarning 'vswhere.exe not found. Verify Visual Studio Enterprise C++ workload manually.'
        return $false
    }
    $vsPath = & $vswhere -latest -products Microsoft.VisualStudio.Product.Enterprise -property installationPath
    if (-not $vsPath) {
        LogWarning 'Visual Studio Enterprise not detected by vswhere.'
        return $false
    }
    LogInfo "Visual Studio Enterprise: $vsPath" -ForegroundColor Green
    $ok = $true

    $clPaths = @(Get-ChildItem -LiteralPath (Join-Path $vsPath 'VC\Tools\MSVC') -Directory -ErrorAction SilentlyContinue |
        ForEach-Object { Join-Path $_.FullName 'bin\Hostx64\x64\cl.exe' } |
        Where-Object { Test-Path -LiteralPath $_ -PathType Leaf })
    if ($clPaths.Count) {
        LogInfo "MSVC x64 compiler present: $($clPaths[0])" -ForegroundColor Green
    }
    else {
        LogWarning 'MSVC x64 compiler not found. Add Desktop development with C++ in Visual Studio Installer.'
        $ok = $false
    }

    $sdkBase = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10'
    $sdkVersion = Get-ChildItem -LiteralPath (Join-Path $sdkBase 'Lib') -Directory -ErrorAction SilentlyContinue |
        Where-Object {
            $v = $_.Name
            $required = "Include\$v\um\Windows.h", "Include\$v\shared\sdkddkver.h", "Include\$v\ucrt\stdio.h",
                        "Lib\$v\um\x64\kernel32.lib", "Lib\$v\ucrt\x64\ucrt.lib"
            -not ($required | Where-Object { -not (Test-Path -LiteralPath (Join-Path $sdkBase $_) -PathType Leaf) })
        } | Select-Object -First 1
    if ($sdkVersion) {
        LogInfo "Windows SDK headers and x64 libraries present: $($sdkVersion.Name)" -ForegroundColor Green
    }
    else {
        LogWarning 'Complete Windows SDK not found. Add a Windows SDK in Visual Studio Installer.'
        $ok = $false
    }
    return $ok
}

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    # --- Pre-flight checks (throw on failure) ---
    # if (-not (Test-Path -LiteralPath $requiredPath)) { throw "Missing: $requiredPath" }

    # --- Changes: guard each one so -WhatIf works ---
    # if ($PSCmdlet.ShouldProcess($target, 'Action')) { }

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
