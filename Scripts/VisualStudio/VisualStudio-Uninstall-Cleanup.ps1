<#
.SYNOPSIS
    Resets Visual Studio Installer channel caches, registry keys, and the
    Installer itself, to recover from a broken VS Installer state.

.DESCRIPTION
    Stops running VS Installer processes, then removes:
      - C:\ProgramData\Microsoft\VisualStudio\Packages\_Channels
      - C:\ProgramData\Microsoft\VisualStudio\Packages
      - HKLM/HKCU ...\VisualStudio\Setup registry keys
      - C:\Program Files (x86)\Microsoft Visual Studio\Installer
    Intended as a pre-step before re-downloading and installing the VS2026
    Enterprise bootstrapper.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be removed without deleting files or registry keys.

.EXAMPLE
    .\VisualStudio-Uninstall-Cleanup.ps1 -WhatIf
    .\VisualStudio-Uninstall-Cleanup.ps1

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        unknown
    Last Modified:  2026-10-05
    Changes:        Converted to standard template: common.ps1 include,
                     LogMessage/LogWarning/LogError output, Admin check,
                     existence checks before every removal, WhatIf support.

#>

[CmdletBinding()]
param(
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

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path $MyInvocation.MyCommand.Definition -Leaf
$exitCode = 0

if ($Quiet) { $ProgressPreference = 'SilentlyContinue' }

$channels = "C:\ProgramData\Microsoft\VisualStudio\Packages\_Channels"
$packages = "C:\ProgramData\Microsoft\VisualStudio\Packages"
$installerPath = "C:\Program Files (x86)\Microsoft Visual Studio\Installer"
$regPaths = @(
    "HKLM:\SOFTWARE\Microsoft\VisualStudio\Setup",
    "HKCU:\SOFTWARE\Microsoft\VisualStudio\Setup"
)

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogMessage "=== Pre-flight Checks ===" -ForegroundColor Cyan
LogPaths

if (-not (IsAdmin)) {
    LogError "This script requires Administrator privileges (ProgramData / HKLM changes). Please run as Administrator."
    exit 1
}

LogMessage "Will target the following if present:"
LogMessage "  $channels"
LogMessage "  $packages"
LogMessage "  $installerPath"
foreach ($p in $regPaths) { LogMessage "  $p" }

LogMessage "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogMessage "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogMessage "=== Resetting Visual Studio Installer Channels ===" -ForegroundColor Cyan

    # ---------------------------------------------------------------------
    # 1. Stop Visual Studio Installer processes
    # ---------------------------------------------------------------------
    foreach ($proc in @("vs_installer", "VisualStudioInstaller")) {
        $running = Get-Process -Name $proc -ErrorAction SilentlyContinue
        if ($running) {
            if ($WhatIf) {
                LogMessage "[WhatIf] Would stop process: $proc"
            } else {
                LogMessage "Stopping process: $proc"
                $running | Stop-Process -Force
            }
        } else {
            LogMessage "Process not running, skipping: $proc"
        }
    }

    # ---------------------------------------------------------------------
    # 2. Remove Installer channel caches
    # ---------------------------------------------------------------------
    foreach ($folder in @($channels, $packages)) {
        if (Test-Path $folder) {
            if ($WhatIf) {
                LogMessage "[WhatIf] Would remove folder: $folder"
            } else {
                LogMessage "Removing folder: $folder"
                Remove-Item $folder -Recurse -Force
            }
        } else {
            LogMessage "Folder not present, skipping: $folder"
        }
    }

    # ---------------------------------------------------------------------
    # 3. Remove Visual Studio Installer registry keys
    # ---------------------------------------------------------------------
    foreach ($path in $regPaths) {
        if (Test-Path $path) {
            if ($WhatIf) {
                LogMessage "[WhatIf] Would remove registry key: $path"
            } else {
                LogMessage "Removing registry key: $path"
                Remove-Item $path -Recurse -Force
            }
        } else {
            LogMessage "Registry key not present, skipping: $path"
        }
    }

    # ---------------------------------------------------------------------
    # 4. Remove old VS Installer itself
    # ---------------------------------------------------------------------
    if (Test-Path $installerPath) {
        if ($WhatIf) {
            LogMessage "[WhatIf] Would remove folder: $installerPath"
        } else {
            LogMessage "Removing Visual Studio Installer folder: $installerPath"
            Remove-Item $installerPath -Recurse -Force
        }
    } else {
        LogMessage "Installer folder not present, skipping: $installerPath"
    }

    LogMessage "=== Cleanup Complete ===" -ForegroundColor Green
    LogMessage "Now download the STABLE VS2026 Enterprise bootstrapper and install."
    LogMessage "=== Script Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    LogMessage "Exiting with code: $exitCode" -ForegroundColor Yellow
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
