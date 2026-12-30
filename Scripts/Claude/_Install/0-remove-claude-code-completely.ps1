#Requires -Version 5.1
<#
.SYNOPSIS
    Completely removes Claude Code and all user-level settings from this computer.

.DESCRIPTION
    Removes:
      - The winget package (Anthropic.ClaudeCode), if installed
      - The npm global install (@anthropic-ai/claude-code), if installed
      - The native installer binary and data folders
      - User config (~\.claude, ~\.claude.json) and app data
      - User-scope CLAUDE_* and ANTHROPIC_* environment variables
      - Stored Claude credentials in Windows Credential Manager

    Junctions and symbolic links are removed as links only; the data they point to
    (for example the private repo) is never deleted.

    Does NOT remove:
      - Project-level .claude folders inside your repositories
      - The CLAUDE_CONFIG_DIR folder (<Dev>\Agents\ClaudeHome) or the private repo data

.PARAMETER Force
    Skip the confirmation prompt.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Preview only; nothing is changed.

.EXAMPLE
    .\0-remove-claude-code-completely.ps1 -WhatIf     # Preview only
    .\0-remove-claude-code-completely.ps1             # Confirm, then remove

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        [original]
    Last Modified:  2026-10-12
    Changes:        2.0.0 Uses CsLib (logging, links, winget helpers). Adds winget uninstall.
                          Links are removed without touching their targets. npm step only
                          runs when the package is actually installed. Pause is skipped when
                          called from another script.
#>

[CmdletBinding(SupportsShouldProcess = $true)]
param(
    [switch]$Force,
    [switch]$Quiet
)

#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.1.0
    $includeLoaded = $false    
    $includePath = Join-Path $env:CSDEV_INCLUDE "CsLib.All-Modules.ps1"
    if (Test-Path -LiteralPath $includePath) {
        . $includePath
        LogInfo "Loaded: $includePath" -ForegroundColor Green
        $includeLoaded = $true
    }
    if (-not $includeLoaded) {
        Write-Error "CsLib.All-Modules.ps1 not found. Searched:`n$includePath"
        exit 1
    }
    LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
[string]$local:scriptName = $MyInvocation.MyCommand.Definition

$exitCode = 0

if ($Quiet) { $ProgressPreference = 'SilentlyContinue' }

$wingetId = 'Anthropic.ClaudeCode'
$npmPkg   = '@anthropic-ai/claude-code'
$userHome = $env:USERPROFILE

$paths = @(
    (Join-Path $userHome '.claude'),
    (Join-Path $userHome '.claude.json'),
    (Join-Path $userHome '.local\bin\claude.exe'),
    (Join-Path $userHome '.local\share\claude'),
    (Join-Path $userHome '.local\state\claude'),
    (Join-Path $env:APPDATA 'npm\claude.cmd'),
    (Join-Path $env:APPDATA 'npm\claude.ps1'),
    (Join-Path $env:APPDATA 'npm\node_modules\@anthropic-ai\claude-code'),
    (Join-Path $env:APPDATA 'Claude Code'),
    (Join-Path $env:LOCALAPPDATA 'Claude Code'),
    (Join-Path $env:LOCALAPPDATA 'claude-cli-nodejs')
)

function Remove-ClaudePath {
    <# Delete a path. A junction or symbolic link is removed as a link only; its target is kept. #>
    param([Parameter(Mandatory)][string]$Path)

    $status = Get-RedirectPath -Source $Path
    if ($status.IsLink) {
        if ($status.Kind -eq 'Folder') { [IO.Directory]::Delete($Path) }
        else                           { [IO.File]::Delete($Path) }
        LogInfo "Removed link only (target kept): $Path -> $($status.Target)"
    }
    else {
        Remove-Item -LiteralPath $Path -Recurse -Force -ErrorAction SilentlyContinue
    }
}

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogInfo "=== Pre-flight Checks ===" -ForegroundColor Cyan

$hasWinget = Test-CommandAvailable 'winget'
$hasNpm    = Test-CommandAvailable 'npm'

if (-not $hasWinget) { LogWarning 'winget not found; skipping the winget package check.' }

LogInfo "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    # ---- 1. Find what is installed -------------------------------------------
    $wingetInstalled = $hasWinget -and (Test-WingetInstalled -Id $wingetId)
    $npmInstalled    = $hasNpm -and ((npm ls -g --depth=0 $npmPkg 2>$null | Out-String) -match 'claude-code')

    $existingPaths = @($paths | Where-Object { Get-RedirectItem -Path $_ })

    $envVars = @([Environment]::GetEnvironmentVariables('User').Keys |
        Where-Object { $_ -like 'CLAUDE_*' -or $_ -like 'ANTHROPIC_*' })

    $credTargets = @(cmdkey /list 2>$null |
        ForEach-Object { if ($_ -match 'Target:\s*(.+)$') { $matches[1].Trim() } } |
        Where-Object { $_ -match 'claude|anthropic' })

    # ---- 2. Preview ----------------------------------------------------------
    LogInfo "Claude Code removal plan" -ForegroundColor Cyan
    LogInfo ("winget package ($wingetId): " + $(if ($wingetInstalled) { 'installed' } else { 'not installed' }))
    LogInfo ("npm package ($npmPkg):      " + $(if ($npmInstalled) { 'installed' } else { 'not installed' }))
    LogInfo ("Files and folders:           " + $(if ($existingPaths) { '' } else { '(none found)' }))
    foreach ($p in $existingPaths) { LogInfo "  $p" }
    LogInfo ("User environment variables:  " + $(if ($envVars) { $envVars -join ', ' } else { '(none found)' }))
    LogInfo ("Stored credentials:          " + $(if ($credTargets) { $credTargets -join ', ' } else { '(none found)' }))

    if (-not ($wingetInstalled -or $npmInstalled -or $existingPaths -or $envVars -or $credTargets)) {
        LogInfo 'Nothing to remove.' -ForegroundColor Green
        return
    }

    # ---- 3. Confirm ----------------------------------------------------------
    if (-not $Force -and -not $WhatIfPreference) {
        LogWarning 'Close all Claude Code sessions before continuing.'
        $answer = Read-Host 'Type YES to permanently remove the items above'
        if ($answer -ne 'YES') {
            LogWarning 'Cancelled.'
            return
        }
    }

    # ---- 4. Remove: packages first, so their own bookkeeping is cleaned up ----
    if ($wingetInstalled -and $PSCmdlet.ShouldProcess("winget $wingetId", 'winget uninstall')) {
        winget uninstall --id $wingetId --exact --silent | Out-Host
        if ($LASTEXITCODE -ne 0) { LogWarning "winget uninstall exited with code $LASTEXITCODE." }
    }

    if ($npmInstalled -and $PSCmdlet.ShouldProcess("npm global $npmPkg", 'npm uninstall -g')) {
        npm uninstall -g $npmPkg 2>$null | Out-Null
        if ($LASTEXITCODE -ne 0) { LogWarning "npm uninstall exited with code $LASTEXITCODE." }
    }

    foreach ($path in $existingPaths) {
        if ($PSCmdlet.ShouldProcess($path, 'Remove')) {
            Remove-ClaudePath -Path $path
            if (Get-RedirectItem -Path $path) {
                LogWarning "Could not fully remove: $path (a file may be in use)"
            }
        }
    }

    foreach ($name in $envVars) {
        if ($PSCmdlet.ShouldProcess($name, 'Remove user environment variable')) {
            [Environment]::SetEnvironmentVariable($name, $null, 'User')
            [Environment]::SetEnvironmentVariable($name, $null, 'Process')
            LogInfo "Removed user env var: $name"
        }
    }

    foreach ($target in $credTargets) {
        if ($PSCmdlet.ShouldProcess($target, 'Remove stored credential')) {
            cmdkey /delete:"$target" | Out-Null
            LogInfo "Removed credential: $target"
        }
    }

    # ---- 5. Verify -----------------------------------------------------------
    if (-not $WhatIfPreference) {
        $leftover = @($paths | Where-Object { Get-RedirectItem -Path $_ })
        if ($leftover) {
            LogWarning 'Some items remain. Close any running Claude processes and run again:'
            foreach ($p in $leftover) { LogWarning "  $p" }
            $exitCode = 1
        }
        else {
            LogInfo 'Claude Code and its user settings have been removed.' -ForegroundColor Green
        }
        LogInfo 'Open a new terminal so environment variable changes take effect.'
    }

    LogInfo "=== Script Completed ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode" -ForegroundColor Yellow
    if (-not $MyInvocation.PSCommandPath) { Pause }   # only when run directly, not from another script
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
