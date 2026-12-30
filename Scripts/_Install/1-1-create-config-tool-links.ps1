#Requires -Version 5.1
<#
.SYNOPSIS
    Redirect tool config folders (Claude Code, VS Code, OmniRoute, Ollama) into
    the private settings repo using junctions.

.DESCRIPTION
    Uses Set-RedirectPath for each entry in $manifests:
      - local folder only: moved into the repo, then linked
      - both exist: local folder renamed to a backup (after confirmation), then linked
      - neither or repo only: linked to the repo folder
      - already linked correctly: no change
    Prompts for Dry-Run (default) or Execute. Close the applications first.

.PARAMETER SettingsPath
    Folder holding the tracked config copies. Default: $CsDev_Private.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\1-1-create-config-tool-links.ps1
    .\1-1-create-config-tool-links.ps1 -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-27
    Changes:        1.2.0 Standard header and include 1.2.0. Uses Set-RedirectPath
                          (junctions) and -SettingsPath in place of the undefined variable.
    Test script:    Test.CsLib.Redirect-Path.ps1
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$SettingsPath,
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

if (-not $SettingsPath) { $SettingsPath = $CsDev_Private }

# Applications: local config folder and its folder under $SettingsPath
$manifests = @(
    @{ Name = 'Claude Code';  LocalPath = "$env:USERPROFILE\.claude"; RepoPath = '.claude' }
    @{ Name = 'VS Code User'; LocalPath = "$env:APPDATA\Code\User";   RepoPath = '.vscode\User' }
    @{ Name = 'OmniRoute';    LocalPath = "$env:APPDATA\omniroute";   RepoPath = 'omniroute' }
    @{ Name = 'Ollama';       LocalPath = "$env:USERPROFILE\.ollama"; RepoPath = '.ollama' }
)

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    if (-not (Test-Path -LiteralPath $SettingsPath)) { throw "Required path not found: $SettingsPath" }
    LogInfo "Settings path: $SettingsPath"

    if (-not $WhatIfPreference -and (Read-Host "Press Enter for Dry-Run, or type Y to Execute") -ne 'y') {
        $WhatIfPreference = $true
    }
    if ($WhatIfPreference) { LogInfo 'DRY-RUN: no changes will be made.' -ForegroundColor Yellow }
    else                   { LogWarning 'EXECUTE: changes will be applied.' }

    foreach ($app in $manifests) {
        $local = $app.LocalPath
        $repo  = Join-Path $SettingsPath $app.RepoPath
        LogInfo "Processing $($app.Name)..." -ForegroundColor Cyan

        $status = Get-RedirectPath -Source $local -Destination $repo
        if ($status.Exists -and -not $status.IsLink -and (Test-Path -LiteralPath $repo) -and -not $WhatIfPreference) {
            if ((Read-Host "  Repo copy exists. Back up $local and link to the repo? [y/N]") -notmatch '^y') {
                LogWarning "$($app.Name) skipped."
                continue
            }
        }

        $result = Set-RedirectPath -Source $local -Destination $repo -LinkType Junction -BackupSource -PassThru
        if (-not $result.Success) { $exitCode = 1 }
    }

    LogInfo "=== Finished ===" -ForegroundColor Green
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
