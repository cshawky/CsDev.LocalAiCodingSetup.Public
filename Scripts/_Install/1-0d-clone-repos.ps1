#Requires -Version 5.1
<#
.SYNOPSIS
    Clone or update the standard set of dev repos under the Dev base path.

.DESCRIPTION
    Clones each repo in $RepoList, or runs 'git pull' if already cloned. Folders
    that are not empty and not git repos are skipped. Then offers a PowerShell
    upgrade and to run 2-1-create-dev-structure.ps1. Safe to re-run.

.PARAMETER DevBasePath
    Root dev folder. Default: C:\Dev.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\1-0d-clone-repos.ps1
    .\1-0d-clone-repos.ps1 -DevBasePath F:\Dev -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        2026-09-14
    Last Modified:  2026-12-27
    Changes:        1.2.0 Standard header and include 1.2.0. Fixed path and
                          parameter for the folder-structure script. Clone path quoted.
    Test script:    None yet
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$DevBasePath,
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

if (-not $DevBasePath) { $DevBasePath = 'C:\Dev' }

# Single source of truth: one repo per entry. RelativePath is under $DevBasePath.
$RepoList = @(
    [PSCustomObject]@{ Name = "_Config";               Url = "https://github.com/cshawky/CsDev.LocalAiCodingSetup.git";         RelativePath = "_Config" }
    [PSCustomObject]@{ Name = "_Private";              Url = "https://github.com/cshawky/CsDev.LocalAiCodingSetup.Private.git"; RelativePath = "_Private" }
    [PSCustomObject]@{ Name = "OmniRoute";             Url = "https://github.com/diegosouzapw/OmniRoute.git";                   RelativePath = "Servers\OmniRoute\repo" }
    [PSCustomObject]@{ Name = "OpenCode";              Url = "https://github.com/anomalyco/opencode.git";                       RelativePath = "Agents\OpenCode\repo" }
    [PSCustomObject]@{ Name = "OpenCodeSecurityAgent"; Url = "https://github.com/red-orbita/opencode-security-agent.git";       RelativePath = "Agents\OpenCodeSecurityAgent\repo" }
    [PSCustomObject]@{ Name = "AwesomeOpenCode";       Url = "https://github.com/awesome-opencode/awesome-opencode.git";        RelativePath = "Agents\AwesomeOpenCode\repo" }
    [PSCustomObject]@{ Name = "ECC";                   Url = "https://github.com/affaan-m/ECC.git";                             RelativePath = "VS\repo\Misc\ECC" }
    [PSCustomObject]@{ Name = "FluentModbus";          Url = "https://github.com/Apollo3zehn/FluentModbus.git";                 RelativePath = "VS\Misc\FluentModbus" }
    [PSCustomObject]@{ Name = "SSH.NET";               Url = "https://github.com/sshnet/SSH.NET.git";                           RelativePath = "VS\Misc\SSH.NET" }
    [PSCustomObject]@{ Name = "Colibri";               Url = "https://github.com/JustVugg/colibri";                             RelativePath = "Servers\Colibri\repo" }
    [PSCustomObject]@{ Name = "Llama.cpp";             Url = "https://github.com/ggml-org/llama.cpp.git";                       RelativePath = "Servers\Llama\Lamma.cpp\repo" }
    [PSCustomObject]@{ Name = "Pi";                    Url = "https://github.com/earendil-works/pi.git";                        RelativePath = "Agents\Pi\repo" }
    [PSCustomObject]@{ Name = "DeepseekHarness";       Url = "https://github.com/deepseek-ai/deepseek-harness";                 RelativePath = "Agents\Deepseek\repo" }
    [PSCustomObject]@{ Name = "Archify";               Url = "https://github.com/tt-a1i/archify.git";                           RelativePath = "VS\Misc\Archify" }
    [PSCustomObject]@{ Name = "IPBan";                 Url = "https://github.com/DigitalRuby/IPBan.git";                        RelativePath = "VS\Misc\IPBan" }
)

$CreateFoldersScript = Join-Path $DevBasePath '_Config\Scripts\_Install\2-1-create-dev-structure.ps1'

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Invoke-GitCommand {
    # Run via cmd.exe so git's progress output stays visible; returns the exit code
    param([Parameter(Mandatory)][string]$Command)
    (Start-Process -FilePath 'cmd.exe' -ArgumentList "/c $Command" -Wait -PassThru).ExitCode
}

function ConvertTo-PowerShellVersion {
    param([string]$Text)
    if ($Text -match '\d+\.\d+\.\d+(\.\d+)?') { return [version]$Matches[0] }
    return $null
}

function Get-WingetPowerShellVersion {
    # -Latest: newest available; otherwise the installed version. $null if unknown.
    param([switch]$Latest)
    if (-not (Test-CommandAvailable 'winget')) { return $null }
    $verb = if ($Latest) { 'show' } else { 'list' }
    $pattern = if ($Latest) { '^\s*Version\s*:' } else { '\bMicrosoft\.PowerShell\b' }
    $line = winget $verb --id Microsoft.PowerShell --exact --source winget 2>$null |
        Where-Object { $_ -match $pattern } | Select-Object -First 1
    ConvertTo-PowerShellVersion $line
}

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogInfo "Dev base path: $DevBasePath"

    # --- Pre-flight ---
    $drive = [IO.Path]::GetPathRoot($DevBasePath)
    $driveInfo = Get-PSDrive -Name $drive.TrimEnd('\', ':') -ErrorAction SilentlyContinue
    if (-not $driveInfo) { throw "Drive $drive does not exist on this machine." }
    LogInfo "Drive check OK: $drive ($([math]::Round($driveInfo.Free / 1GB, 1)) GB free)"
    if (-not (Test-CommandAvailable 'git')) { throw 'git was not found on PATH. Run 1-0c-install-pre-requisites.ps1 first.' }

    # --- Read-only: current state of each repo ---
    $Repos = foreach ($Entry in $RepoList) {
        $path = Join-Path $DevBasePath $Entry.RelativePath
        $action = if (Test-Path (Join-Path $path '.git')) { 'pull' }
                  elseif ((Test-Path $path) -and (Get-ChildItem -Path $path -Force | Select-Object -First 1)) { 'blocked' }
                  else { 'clone' }
        [PSCustomObject]@{ Name = $Entry.Name; Url = $Entry.Url; Path = $path; Action = $action }
    }

    LogInfo '--- Summary of what will be done ---'
    foreach ($Repo in $Repos) {
        switch ($Repo.Action) {
            'clone'   { LogInfo "  - $($Repo.Name): CLONE into $($Repo.Path)" }
            'pull'    { LogInfo "  - $($Repo.Name): PULL $($Repo.Path)" }
            'blocked' { LogWarning "  - $($Repo.Name): $($Repo.Path) is not empty and not a git repo -- SKIPPED" }
        }
    }

    $Actionable = @($Repos | Where-Object { $_.Action -ne 'blocked' })
    if (-not $Actionable.Count) { LogInfo 'Nothing to do.'; return }
    if ($WhatIfPreference) { LogInfo 'WhatIf: no changes made.'; return }

    $answer = "$(Read-Host 'Proceed? Y = confirm each repo, N = abort, A or Enter = all')".Trim()
    if ($answer -match '^n') { LogWarning 'Aborted by user. No changes made.'; return }
    $confirmEach = $answer -match '^y'

    # --- Changes ---
    foreach ($Repo in $Actionable) {
        LogInfo "--- $($Repo.Name) ---"
        if ($confirmEach -and (Read-Host "Proceed with $($Repo.Name)? [y/N]") -notmatch '^y') {
            LogWarning "Skipping $($Repo.Name)."
            continue
        }

        if ($Repo.Action -eq 'clone') {
            EnsureDirectory -Path (Split-Path $Repo.Path -Parent)
            $command = "git clone $($Repo.Url) `"$($Repo.Path)`""
        }
        else {
            $command = "git -C `"$($Repo.Path)`" pull"
        }

        LogInfo "Running: $command"
        $code = Invoke-GitCommand $command
        if ($code -ne 0) {
            LogError "$($Repo.Name): git $($Repo.Action) failed (exit code $code)."
            $exitCode = 1
        }
        else {
            LogInfo "$($Repo.Name): $($Repo.Action) OK" -ForegroundColor Green
        }
    }

    # --- Verification ---
    LogInfo '--- Verification ---'
    foreach ($Repo in $Repos) {
        if (Test-Path (Join-Path $Repo.Path '.git')) { LogInfo "$($Repo.Name) : OK -- $($Repo.Path)" -ForegroundColor Green }
        else { LogError "$($Repo.Name) : NOT a git repo at $($Repo.Path)" }
    }

    # --- Optional: PowerShell upgrade (only meaningful for 7.x) ---
    $installed = Get-WingetPowerShellVersion
    $latest = Get-WingetPowerShellVersion -Latest
    if ($installed -and $latest -and $installed -lt $latest) {
        if ((Read-Host "PowerShell $installed -> $latest. Upgrade via winget now? [y/N]") -match '^y') {
            Install-Packages -packages @(@{ id = 'Microsoft.PowerShell' }) -Unattended -IfInstalled Update
        }
    }

    # --- Optional: folder structure ---
    if ((Read-Host "Create the full development folder structure under ${DevBasePath}? [y/N]") -match '^y') {
        if (Test-Path -LiteralPath $CreateFoldersScript) {
            $LogAppend = $true    # The child script reloads the library; keep this log
            & $CreateFoldersScript -DevBasePath $DevBasePath
            if ($LASTEXITCODE -ne 0) { LogError "Folder structure script failed."; $exitCode = 1 }
        }
        else {
            LogError "Cannot find: $CreateFoldersScript"
            $exitCode = 1
        }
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
