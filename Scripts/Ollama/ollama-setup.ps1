<#
.SYNOPSIS
    Points Ollama at C:\Dev\Models\GGUF\Ollama for model storage.

.DESCRIPTION
    Ollama has no central config file -- it reads env vars once at server
    startup, so this sets OLLAMA_MODELS (Machine scope) persistently and
    optionally relocates %USERPROFILE%\.ollama to the Config repo via a
    directory junction. Run once per machine, then restart Ollama (quit tray
    icon, relaunch).

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done without making changes (no directory creation,
    env var changes, or file moves).

.EXAMPLE
    .\ollama-setup.ps1
    .\ollama-setup.ps1 -WhatIf

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        unknown
    Last Modified:  2026-10-05
    Changes:        Converted to standard template: multi-path common.ps1
                     include, WhatIf support, fixed $OllamaPath typo (was
                     undefined; now uses $OllamaConfigPath from common.ps1).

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

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogMessage "=== Pre-flight Checks ===" -ForegroundColor Cyan
LogPaths

if (-not (IsAdmin)) {
    LogError "This script requires Administrator privileges. Please run as Administrator."
    exit 1
}

$ModelPath = (Join-Path $ModelBase "GGUF\Ollama")
$OllamaUserHome = "$env:USERPROFILE\.ollama"

LogMessage "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogMessage "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogMessage "Target model storage: $ModelPath"
    LogMessage "Target Ollama config relocation: $OllamaConfigPath"

    # ---------------------------------------------------------------------
    # 1. Ensure model directory exists
    # ---------------------------------------------------------------------
    if (-not (Test-Path $ModelPath)) {
        if ($WhatIf) {
            LogMessage "[WhatIf] Would create directory: $ModelPath"
        } else {
            try {
                New-Item -ItemType Directory -Path $ModelPath -Force | Out-Null
                LogMessage "Created directory: $ModelPath"
            }
            catch {
                LogError "Failed to create $ModelPath : $_"
                exit 1
            }
        }
    }
    else {
        LogMessage "Directory already exists: $ModelPath"
    }

    # ---------------------------------------------------------------------
    # 2. Set OLLAMA_MODELS for all users (Machine scope)
    # ---------------------------------------------------------------------
    $CurrentValue = [Environment]::GetEnvironmentVariable("OLLAMA_MODELS", "Machine")
    if ($CurrentValue -eq $ModelPath) {
        LogWarning "OLLAMA_MODELS already set to $ModelPath"
    }
    elseif ($WhatIf) {
        LogMessage "[WhatIf] Would set OLLAMA_MODELS (Machine) to $ModelPath (currently: $CurrentValue)"
    }
    else {
        try {
            [Environment]::SetEnvironmentVariable("OLLAMA_MODELS", $ModelPath, "Machine")
            LogMessage "OLLAMA_MODELS set to $ModelPath (Machine scope)"
        }
        catch {
            LogError "Failed to set OLLAMA_MODELS: $_"
            exit 1
        }
    }

    # ---------------------------------------------------------------------
    # 3. Optional: relocate ~/.ollama to Config repo via directory junction
    # ---------------------------------------------------------------------
    $JunctionExists = (Get-Item -Path $OllamaUserHome -Force -ErrorAction SilentlyContinue).Attributes -band [System.IO.FileAttributes]::ReparsePoint

    if ($JunctionExists) {
        LogWarning "Directory junction already exists at $OllamaUserHome"
    }
    elseif (Test-Path $OllamaUserHome) {
        if ($WhatIf) {
            LogMessage "[WhatIf] Would move $OllamaUserHome to $OllamaConfigPath and create a junction back"
        }
        else {
            LogMessage "Moving $OllamaUserHome to $OllamaConfigPath"
            # Ensure Ollama is not running before moving its data.
            $OllamaProcess = Get-Process ollama -ErrorAction SilentlyContinue
            if ($OllamaProcess) {
                LogError "Ollama is still running. Please quit Ollama from the system tray first."
                exit 1
            }

            Move-Item -Path $OllamaUserHome -Destination $OllamaConfigPath -Force
            LogMessage "Moved $OllamaUserHome to $OllamaConfigPath"

            cmd /c mklink /J "$OllamaUserHome" "$OllamaConfigPath"
            LogMessage "Created directory junction: $OllamaUserHome -> $OllamaConfigPath"
        }
    }
    else {
        LogMessage "$OllamaUserHome does not exist (normal on first install)"
    }

    # Optional extras - uncomment as needed and re-run:
    # [Environment]::SetEnvironmentVariable("OLLAMA_HOST", "0.0.0.0:11434", "Machine")
    # [Environment]::SetEnvironmentVariable("OLLAMA_KEEP_ALIVE", "30m", "Machine")
    # [Environment]::SetEnvironmentVariable("OLLAMA_CONTEXT_LENGTH", "8192", "Machine")
    # [Environment]::SetEnvironmentVariable("OLLAMA_FLASH_ATTENTION", "1", "Machine")

    LogMessage "Setup complete."
    LogMessage "Quit Ollama from the system tray and relaunch it (or open a new terminal) for changes to take effect."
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
