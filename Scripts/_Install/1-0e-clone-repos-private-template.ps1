#Requires -Version 5.1
<#
.SYNOPSIS
    Clone or update the PRIVATE dev repos into the Dev base path.

.DESCRIPTION
    Clones each repo in $RepoList, or runs 'git pull' if already cloned. Folders
    that are not empty and not git repos are skipped. Safe to re-run.

.PARAMETER DevBasePath
    Root dev folder. Default: C:\Dev.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\1-0e-clone-repos-private-template.ps1
    .\1-0e-clone-repos-private-template.ps1 -DevBasePath F:\Dev -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-27
    Changes:        1.2.0 Standard header and include 1.2.0. Fixed private repo URL
                          and target folder (_Private).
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
    [PSCustomObject]@{ Name = "_Private";      Url = "https://github.com/cshawky/CsDev.LocalAiCodingSetup.Private.git"; RelativePath = "_Private" }
    [PSCustomObject]@{ Name = "CsTool.Logger"; Url = "https://github.com/cshawky/CsTool.Logger.git";                    RelativePath = "VS\CShawky\CsTool.Logger" }
)

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Invoke-GitCommand {
    # Run via cmd.exe so git's progress output stays visible; returns the exit code
    param([Parameter(Mandatory)][string]$Command)
    (Start-Process -FilePath 'cmd.exe' -ArgumentList "/c $Command" -Wait -PassThru).ExitCode
}

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogInfo "Dev base path: $DevBasePath"

    $drive = [IO.Path]::GetPathRoot($DevBasePath)
    if (-not (Get-PSDrive -Name $drive.TrimEnd('\', ':') -ErrorAction SilentlyContinue)) {
        throw "Drive $drive does not exist on this machine."
    }
    if (-not (Test-CommandAvailable 'git')) { throw 'git was not found on PATH. Run 1-0c-install-pre-requisites.ps1 first.' }

    foreach ($Repo in $RepoList) {
        $path = Join-Path $DevBasePath $Repo.RelativePath
        $isRepo = Test-Path (Join-Path $path '.git')

        if (-not $isRepo -and (Test-Path $path) -and (Get-ChildItem -Path $path -Force | Select-Object -First 1)) {
            LogWarning "$($Repo.Name): $path is not empty and not a git repo -- SKIPPED"
            continue
        }

        $verb = if ($isRepo) { 'pull' } else { 'clone' }
        if (-not $PSCmdlet.ShouldProcess($path, "git $verb")) { continue }

        if ($isRepo) {
            $command = "git -C `"$path`" pull"
        }
        else {
            EnsureDirectory -Path (Split-Path $path -Parent)
            $command = "git clone $($Repo.Url) `"$path`""
        }

        LogInfo "Running: $command"
        $code = Invoke-GitCommand $command
        if ($code -ne 0) {
            LogError "$($Repo.Name): git $verb failed (exit code $code)."
            $exitCode = 1
        }
        else {
            LogInfo "$($Repo.Name): $verb OK" -ForegroundColor Green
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
