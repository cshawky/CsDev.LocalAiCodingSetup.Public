#Requires -Version 5.1
<#
.SYNOPSIS
    Copy versioned scripts to TXT files

.DESCRIPTION
    Clears files from the TXT subfolder, then copies versioned .ps1, .psd1 and .cmd files from the launch working directory. Original files are unchanged. Files without a valid version are copied as v0.0.0 and reported. On errors, the console pauses before exit.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\Copy-Scripts-to-Txt.ps1
    .\Copy-Scripts-to-Txt.ps1 -WhatIf
    .\Copy-Scripts-to-Txt.ps1 -Quiet

.NOTES
    Version:        1.1.3
    Author:         CShawky
    Created:        [YYYY-MM-DD]
    Last Modified:  [YYYY-MM-DD]
    Changes:        1.1.3 Use launch working directory for source and TXT folder.
                  1.1.2 Copy missing versions as v0.0.0; count and pause on errors.
                  1.1.1 Place version before source extension.
                  1.1.0 Clear TXT and add versioned filenames.
                  1.0.0 Initial version
    Test script:    Test.Copy-Scripts-to-Txt.ps1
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
    if ($Host.Name -eq 'ConsoleHost' -and [Environment]::UserInteractive) {
        Read-Host 'Press Enter to close this window' | Out-Null
    }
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

# Uncomment if administrator rights are required (relaunches elevated)
# RunAsAdmin

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path -Path $PSCommandPath -Leaf
$sourceDir = (Get-Location).ProviderPath
$exitCode = 0

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Get-SourceVersion {
    [CmdletBinding()]
    param([Parameter(Mandatory)][System.IO.FileInfo]$File)

    $content = [IO.File]::ReadAllText($File.FullName)
    $pattern = $null
    switch ($File.Extension.ToLowerInvariant()) {
        '.ps1' {
            $pattern = @(
                '(?im)^\s*\$CsLibVersion\s*=\s*["''](?<v>\d+\.\d+\.\d+)["'']',
                '(?im)^\s*Version\s*:\s*v?(?<v>\d+\.\d+\.\d+)\b'
            )
        }
        '.cmd' {
            $pattern = @(
                '(?im)^\s*set\s+["'']?VERSION\s*=\s*v?(?<v>\d+\.\d+\.\d+)\b',
                '(?im)^\s*(?:rem\s+|::\s*)Version\s*[:=]\s*v?(?<v>\d+\.\d+\.\d+)\b'
            )
        }
        '.psd1' {
            $pattern = @(
                '(?im)^\s*Version\s*=\s*["''](?<v>\d+\.\d+\.\d+)["'']'
            )
        }
    }
    foreach ($expression in $pattern) {
        $match = [regex]::Match($content, $expression)
        if ($match.Success) { return $match.Groups['v'].Value }
    }
    return $null
}
#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    $txtDir = Join-Path $sourceDir 'TXT'
    if (-not (Test-Path -LiteralPath $txtDir -PathType Container)) {
        if ($PSCmdlet.ShouldProcess($txtDir, 'Create directory')) {
            New-Item -ItemType Directory -Path $txtDir -ErrorAction Stop | Out-Null
        }
    }

    # Delete files only; do not traverse or remove subdirectories.
    if (Test-Path -LiteralPath $txtDir -PathType Container) {
        foreach ($oldFile in @(Get-ChildItem -LiteralPath $txtDir -File -Force -ErrorAction Stop)) {
            if ($PSCmdlet.ShouldProcess($oldFile.FullName, 'Delete existing TXT file')) {
                Remove-Item -LiteralPath $oldFile.FullName -Force -ErrorAction Stop
            }
        }
    }

    $copied = 0
    $missingVersion = 0
    $sources = @(Get-ChildItem -LiteralPath $sourceDir -File -ErrorAction Stop |
        Where-Object { $_.Extension -in @('.ps1', '.psd1', '.cmd') })
    foreach ($source in $sources) {
        $version = Get-SourceVersion -File $source
        if (-not $version) {
            $version = '0.0.0'
            $missingVersion++
            LogWarning "Missing valid X.Y.Z version: $($source.Name); copying as v0.0.0"
        }
        $target = Join-Path $txtDir ('{0}-v{1}{2}.txt' -f $source.BaseName, $version, $source.Extension)
        if ($PSCmdlet.ShouldProcess($target, "Copy $($source.Name)")) {
            Copy-Item -LiteralPath $source.FullName -Destination $target -Force -ErrorAction Stop
            LogInfo "Copied: $($source.Name) -> $(Split-Path $target -Leaf)"
            $copied++
        }
    }
    LogInfo "Copied: $copied; missing versions: $missingVersion"
    if ($missingVersion -gt 0) {
        LogWarning "$missingVersion file(s) had no valid version and were copied as v0.0.0."
        $exitCode = 1
    }
    if ($exitCode -eq 0) {
        LogInfo '=== Completed Successfully ===' -ForegroundColor Green
    }
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode"
    if ($exitCode -ne 0 -and $Host.Name -eq 'ConsoleHost' -and [Environment]::UserInteractive) {
        Read-Host 'Errors detected. Press Enter to close this window' | Out-Null
    }
    exit $exitCode
}
#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
