#Requires -Version 5.1
<#
.SYNOPSIS
    Scaffold the standard Dev folder layout.

.DESCRIPTION
    Creates missing folders under the Dev base path. Safe to re-run; never deletes
    or overwrites. Empty folders created under _Config get a .gitkeep file.

.PARAMETER DevBasePath
    Root folder to scaffold under. Prompted if omitted (default C:\Dev).

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\2-1-create-dev-structure.ps1
    .\2-1-create-dev-structure.ps1 -DevBasePath F:\Dev -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-27
    Changes:        1.2.0 Standard header and include 1.2.0. _Config/_Include/_Install
                          folder names. LogInfo.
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

if (-not $DevBasePath) {
    $entered = Read-Host 'Enter the base path to scaffold [C:\Dev]'
    $DevBasePath = if ([string]::IsNullOrWhiteSpace($entered)) { 'C:\Dev' } else { $entered }
}

$Folders = @(
    'Source'
    'Servers\Colibri\repo'
    'Servers\Colibri\bin'
    '_Config\docs'
    '_Config\Scripts\_Install'
    '_Config\Scripts\_Include'
    '_Config\Scripts\_Templates'
    '_Config\Scripts\Log'
    '_Config\.vscode'
    'Models\HuggingFace'
    'Models\Colibri'
    'Models\GGUF\Ollama'
    'Models\GGUF\LMStudio'
    'Temp'
    'VS\LocalNuGetFeed'
    'VS\repo\Misc'
    'VS\repo\CShawky'
)

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    LogInfo "Base path: $DevBasePath"

    $drive = [IO.Path]::GetPathRoot($DevBasePath)
    if (-not $drive) { throw "Use a full path like C:\Dev, not: $DevBasePath" }
    $driveInfo = Get-PSDrive -Name $drive.TrimEnd('\', ':') -ErrorAction SilentlyContinue
    if (-not $driveInfo) { throw "Drive $drive does not exist on this machine." }
    LogInfo "Drive check OK: $drive ($([math]::Round($driveInfo.Free / 1GB, 1)) GB free)"

    $configPath = Join-Path $DevBasePath '_Config'
    $configIsGitRepo = Test-Path (Join-Path $configPath '.git')
    if ($configIsGitRepo) { LogInfo "$configPath is a git repo. Tracked files will not be touched." }

    foreach ($folder in $Folders) {
        $fullPath = Join-Path $DevBasePath $folder
        if (Test-Path -LiteralPath $fullPath) {
            LogInfo "Exists, skipping: $fullPath"
            continue
        }
        if (-not $PSCmdlet.ShouldProcess($fullPath, 'Create folder')) { continue }

        EnsureDirectory -Path $fullPath
        if ($folder -like '_Config\*') {
            New-Item -ItemType File -Path (Join-Path $fullPath '.gitkeep') -Force | Out-Null
        }
    }

    if (-not $configIsGitRepo -and -not $WhatIfPreference) {
        LogWarning '_Config is not a git repo. Clone the config repo into it (1-0d-clone-repos.ps1).'
    }
    LogInfo 'After installing Anaconda, run 3-1-configure-anaconda-navigator.ps1.'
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
