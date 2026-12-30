#Requires -Version 5.1
<#
.SYNOPSIS
    Install or update the applications the dev environment needs (winget).

.DESCRIPTION
    Relaunches elevated, asks to close running Git for Windows processes, installs
    the package lists, then checks Visual Studio Enterprise has MSVC and a Windows
    SDK (diagnostic only). Exit code 1 if any package or check fails.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\1-0c-install-pre-requisites.ps1

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-27
    Changes:        1.1.0 Standard header and include 1.2.0. Git processes are only
                          stopped after confirmation. LogWarning replaces Write-Warning.
    Test script:    Test.CsLib.App-Install.ps1
#>

[CmdletBinding()]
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

LogWarning "This script is being superseded by 1-install-dev-packages.ps1"

# Machine-scope installs need elevation; relaunches this script elevated if needed
RunAsAdmin

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path -Path $PSCommandPath -Leaf
$exitCode = 0

$InitialPackages = @(
    @{ Id = 'TortoiseGit.TortoiseGit';         Scope = 'machine' }
    @{ Id = 'Git.Git';                         Scope = 'machine' } # Git CLI required for cloning
    @{ Id = 'Microsoft.PowerShell' }          # 7.7+ is MSIX-only; --scope machine failed with 0x80070005
    @{ Id = 'Microsoft.VisualStudioCode';      Scope = 'machine' }
)

$packages = @(
    @{ Id = '7zip.7zip';                       Scope = 'machine' }
    @{ Id = 'KeePassXCTeam.KeePassXC';         Scope = 'machine' }
    @{ Id = 'WinMerge.WinMerge';               Scope = 'machine' }
    @{ Id = 'MSYS2.MSYS2';                     Scope = 'machine'; DetectPath = 'C:\msys64\usr\bin\bash.exe' }
    @{ Id = 'OpenJS.NodeJS.LTS';               Scope = 'machine' }
    @{ Id = 'Anaconda.Anaconda3';              Scope = 'machine' }
    @{ Id = 'astral-sh.uv';                    Scope = 'machine' }
    @{ Id = 'JohnMacFarlane.Pandoc';           Scope = 'machine' }
    @{ Id = 'Docker.DockerDesktop';            Scope = 'machine' }
    @{ Id = 'Python.Python.3.14';              Scope = 'machine' }
    @{ Id = 'Oven-sh.Bun';                     Scope = 'user'    }
    @{ Id = 'Rustlang.Rustup';                 Scope = 'user'    } # Cargo/Rust; repo pins toolchain
    @{ Id = 'Google.Antigravity';              Scope = 'user'    }
    @{ Id = 'Anthropic.Claude';                Scope = 'user'    }
    @{ Id = 'Anthropic.ClaudeCode';            Scope = 'user'    }
    @{ Id = 'MoonshotAI.Kimi';                 Scope = 'user'    }
    @{ Id = 'GitHub.Copilot';                  Scope = 'user'    }
    @{ Id = 'GitHub.GitHubDesktop';            Scope = 'user'    }
    @{ Id = 'ShareX.ShareX';                   Scope = 'user'    }
    @{ Id = 'Ollama.Ollama';                   Scope = 'user'    }
    @{ Id = 'ElementLabs.LMStudio';            Scope = 'user'    }
)

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    # Running Git processes block the Git.Git upgrade
    try {
        Request-CsProcessStopByExecutableRoot -PathRoot "$env:ProgramFiles\Git", "$env:LOCALAPPDATA\Programs\Git" `
            -Prompt 'Stop these Git processes so Git can be upgraded? Save work first. [y/N]'
    }
    catch {
        LogWarning "Git processes left running: $($_.Exception.Message)"
    }

    $abortRequested = $false
    foreach ($packageSet in @($InitialPackages, $packages)) {
        if ($abortRequested) { break }
        $outcomes = @(Install-Packages -packages $packageSet -PassThru)
        if (-not $outcomes.Count) {
            LogWarning 'Install-Packages returned no results.'
            $exitCode = 1
            continue
        }
        foreach ($outcome in $outcomes) {
            if ($outcome.Action -eq 'Aborted') {
                LogWarning 'Package installation aborted by user.'
                $abortRequested = $true
                $exitCode = 1
            }
            elseif (-not $outcome.Success) {
                LogWarning "Package failed: $($outcome.Id); action=$($outcome.Action); exit=$($outcome.ExitCode)"
                $exitCode = 1
            }
        }
    }

    if (-not (Test-VisualStudioCpp)) { $exitCode = 1 }

    LogInfo "=== Finished ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogWarning "This script is being superseded by 1-install-dev-packages.ps1"
    LogInfo "Exiting with code: $exitCode"
    exit $exitCode
}

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
