#Requires -Version 5.1
<#
.SYNOPSIS
    Install Claude Code with winget, with its config redirected into the private repo.

.DESCRIPTION
    1. Pre-flight checks (winget, symbolic link rights)
    2. Asks whether to uninstall first (runs 0-remove-claude-code-completely.ps1)
    3. Sets CLAUDE_CONFIG_DIR = %CSDEV_BASE%\Agents\ClaudeHome (user scope)
    4. Redirects items in ClaudeHome into %CSDEV_BASE%\_Private\Claude\:
         _Shared        shared across computers (settings, CLAUDE.md, agents, commands, skills, hooks)
         <COMPUTERNAME> computer-specific, backed up in the repo (.claude.json, projects, history, plugins)
         _Local         never stored in the repo (settings.local.json)
       Existing correct links are skipped. If both ends hold data, the ClaudeHome copy is
       renamed to a timestamped backup and the private-repo copy is kept.
       Also links ~\.claude (junction) to ClaudeHome, because other applications assume that
       path and ignore CLAUDE_CONFIG_DIR.
    5. Selects the router (-Router): OmniRoute (default) or Anthropic.
       OmniRoute writes ANTHROPIC_BASE_URL into ~Local\settings.local.json (this computer
       only, never in the repo) and keeps ANTHROPIC_AUTH_TOKEN as a user environment
       variable, never in a file.
    6. Installs Anthropic.ClaudeCode with winget (updates if already installed)
    7. Verifies the claude command

.PARAMETER Uninstall
    Ask (default), Yes or No. Controls the uninstall-first step.

.PARAMETER Router
    Ask (default: prompts, Enter = OmniRoute), OmniRoute or Anthropic. Anthropic removes the
    OmniRoute settings and uses Claude Code's normal Anthropic endpoint.

.PARAMETER OmniRouteUrl
    OmniRoute gateway root for this computer. Default http://localhost:20128.
    A trailing slash or /v1 suffix is removed.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done without making changes.

.EXAMPLE
    .\1-install-claude-code.ps1
    .\1-install-claude-code.ps1 -Uninstall No -Router OmniRoute -OmniRouteUrl http://myserver:20128
    .\1-install-claude-code.ps1 -Uninstall No -Router Anthropic -WhatIf

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        2026-10-12
    Last Modified:  2026-11-29
    Changes:        1.2.0 Adds ~\.claude junction to ClaudeHome
                    1.1.0 Adds -Router (OmniRoute default, or Anthropic) and -OmniRouteUrl
                    1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [ValidateSet('Ask', 'Yes', 'No')]
    [string]$Uninstall = 'Ask',

    [ValidateSet('Ask', 'OmniRoute', 'Anthropic')]
    [string]$Router = 'Ask',

    [string]$OmniRouteUrl = 'http://localhost:20128',

    [switch]$Quiet,
    [switch]$WhatIf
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

$wingetId        = 'Anthropic.ClaudeCode'
$uninstallScript = Join-Path $ScriptPath 'Claude\_Install\0-remove-claude-code-completely.ps1'

$claudeHome    = Join-Path $AgentBase 'ClaudeHome'
$homeClaude    = Join-Path $env:USERPROFILE '.claude'
$claudePrivate = Join-Path $PrivatePath 'Claude'
# Split the sub component folders into Shared, Computer, and Local scopes
#$scopeFolders  = @{
#    Shared   = Join-Path $claudePrivate '_Shared'
#    Computer = Join-Path $claudePrivate $computer
#    Local    = Join-Path $claudePrivate '_Local'
$scopeFolders  = @{
    Shared   = Join-Path $claudePrivate $computer
    Computer = Join-Path $claudePrivate $computer
    Local    = Join-Path $claudePrivate $computer
}

# Items inside ClaudeHome that are redirected into the private repo.
# Type: Junction = folder, SymbolicLink = file. Seed = initial content when new JSON file.
$links = @(
    @{ Scope = 'Shared';   Name = 'settings.json';       Type = 'SymbolicLink'; Seed = '{}' }
    @{ Scope = 'Shared';   Name = 'CLAUDE.md';           Type = 'SymbolicLink' }
    @{ Scope = 'Shared';   Name = 'agents';              Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'commands';            Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'skills';              Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'hooks';               Type = 'Junction' }
    @{ Scope = 'Computer'; Name = '.claude.json';        Type = 'SymbolicLink'; Seed = '{}' }
    @{ Scope = 'Computer'; Name = 'history.jsonl';       Type = 'SymbolicLink' }
    @{ Scope = 'Computer'; Name = 'projects';            Type = 'Junction' }
    @{ Scope = 'Computer'; Name = 'plugins';             Type = 'Junction' }
    @{ Scope = 'Local';    Name = 'settings.local.json'; Type = 'SymbolicLink'; Seed = '{}' }
)

function Set-ClaudeRouter {
    <# Point Claude Code at OmniRoute (default) or Anthropic via ~Local\settings.local.json. #>
    $choice = $Router
    if ($choice -eq 'Ask') {
        $answer = "$(Read-Host 'Router: [O]mniRoute (default) or [A]nthropic? [O/A]')".Trim().ToUpper()
        $choice = if ($answer -like 'A*') { 'Anthropic' } else { 'OmniRoute' }
    }
    LogInfo "Router: $choice" -ForegroundColor Cyan

    $file    = Join-Path $claudeHome 'settings.local.json'
    $managed = @('ANTHROPIC_BASE_URL', 'CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY')

    # Normalise the URL: no trailing slash, no /v1 suffix
    $url = $OmniRouteUrl.Trim().TrimEnd('/') -replace '/v1$', ''
    if ($choice -eq 'OmniRoute' -and $url -notmatch '^https?://') {
        throw "OmniRouteUrl must start with http:// or https:// (got '$OmniRouteUrl')."
    }

    if ($WhatIf) {
        LogInfo "WhatIf: would configure router '$choice' in $file"
        return
    }

    # Read current settings and keep everything except the keys this script manages
    $json = '{}'
    if (Test-Path -LiteralPath $file) {
        $raw = [IO.File]::ReadAllText($file)
        if ($raw.Trim()) { $json = $raw }
    }
    $settings = $json | ConvertFrom-Json
    $before   = $settings | ConvertTo-Json -Depth 10

    $envMap = [ordered]@{}
    if ($settings.PSObject.Properties['env']) {
        foreach ($p in $settings.env.PSObject.Properties) { $envMap[$p.Name] = $p.Value }
    }
    foreach ($k in $managed) { $envMap.Remove($k) }
    if ($choice -eq 'OmniRoute') {
        $envMap['ANTHROPIC_BASE_URL'] = $url
        $envMap['CLAUDE_CODE_ENABLE_GATEWAY_MODEL_DISCOVERY'] = '1'
    }

    if ($envMap.Count -gt 0) {
        $settings | Add-Member -NotePropertyName env -NotePropertyValue ([PSCustomObject]$envMap) -Force
    }
    elseif ($settings.PSObject.Properties['env']) {
        $settings.PSObject.Properties.Remove('env')
    }

    $after = $settings | ConvertTo-Json -Depth 10
    if ($after -eq $before) {
        LogInfo "settings.local.json already up to date: $file"
    }
    else {
        [IO.File]::WriteAllText($file, $after, (New-Object System.Text.UTF8Encoding($false)))
        LogInfo "Updated router settings: $file"
    }

    if ($choice -eq 'OmniRoute') {
        # The token lives only in a user environment variable, never in a file or the log
        if ([Environment]::GetEnvironmentVariable('ANTHROPIC_AUTH_TOKEN', 'User')) {
            LogInfo 'ANTHROPIC_AUTH_TOKEN is already set (user).'
        }
        else {
            $secure = Read-Host 'OmniRoute API key for ANTHROPIC_AUTH_TOKEN (Enter to skip)' -AsSecureString
            $bstr   = [Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
            try     { $plain = [Runtime.InteropServices.Marshal]::PtrToStringBSTR($bstr) }
            finally { [Runtime.InteropServices.Marshal]::ZeroFreeBSTR($bstr) }

            if ($plain) { SetUserEnvVarIfChanged -Name 'ANTHROPIC_AUTH_TOKEN' -Value $plain }
            else        { LogWarning 'No token entered. Set the user env var ANTHROPIC_AUTH_TOKEN before running claude.' }
        }

        try {
            [void](Invoke-WebRequest -Uri $url -UseBasicParsing -TimeoutSec 3 -ErrorAction Stop)
            LogInfo "OmniRoute reachable at $url"
        }
        catch {
            if ($_.Exception.Response) { LogInfo "OmniRoute reachable at $url" }
            else { LogWarning "OmniRoute not reachable at $url. Start it before running claude." }
        }
    }
    else {
        foreach ($name in 'ANTHROPIC_AUTH_TOKEN', 'ANTHROPIC_BASE_URL') {
            if ([Environment]::GetEnvironmentVariable($name, 'User')) {
                LogWarning "User env var $name is set and may override the Anthropic default. Remove it if unintended."
            }
        }
    }
}

function Set-ClaudeLink {
    param([Parameter(Mandatory)][hashtable]$Item)

    $src = Join-Path $claudeHome $Item.Name
    $dst = Join-Path $scopeFolders[$Item.Scope] $Item.Name

    # Check first: already correct = nothing to do
    $status = Get-RedirectPath -Source $src -Destination $dst
    if ($status.IsCorrect -and $status.TargetExists) {
        LogInfo "Already linked, skipping: $($Item.Name)"
        return $true
    }

    # New JSON file on both sides: seed it so Claude Code never reads an empty file
    if ($Item.Seed -and -not (Test-Path -LiteralPath $dst) -and -not $status.Exists) {
        if ($WhatIf) {
            LogInfo "WhatIf: would create $dst with '$($Item.Seed)'"
        }
        else {
            [IO.File]::WriteAllText($dst, $Item.Seed, (New-Object System.Text.UTF8Encoding($false)))
            LogInfo "Seeded: $dst"
        }
    }

    $r = Set-RedirectPath -Source $src -Destination $dst -LinkType $Item.Type `
        -BackupSource -PassThru -WhatIf:$WhatIf
    return [bool]($r -and $r.Success)
}

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogInfo "=== Pre-flight Checks ===" -ForegroundColor Cyan

if (-not (Test-CommandAvailable 'winget')) {
    LogError 'winget was not found. Install "App Installer" from the Microsoft Store.'
    exit 1
}

# File symbolic links need elevation or Windows Developer Mode (junctions do not)
$devMode = (Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\AppModelUnlock' `
    -Name AllowDevelopmentWithoutDevLicense -ErrorAction SilentlyContinue).AllowDevelopmentWithoutDevLicense -eq 1
if (-not (Test-IsAdmin) -and -not $devMode) {
    LogError 'File symbolic links need an elevated prompt or Windows Developer Mode.'
    exit 1
}

if (-not (Test-Path -LiteralPath $PrivatePath -PathType Container)) {
    LogError "Private repo folder not found: $PrivatePath (clone it first)."
    exit 1
}

LogInfo "ClaudeHome (CLAUDE_CONFIG_DIR): $claudeHome"
LogInfo "Private repo folder:             $claudePrivate"
LogInfo "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    # 1. Optional uninstall
    $doUninstall = switch ($Uninstall) {
        'Yes'   { $true }
        'No'    { $false }
        default { (Read-Host 'Uninstall Claude Code completely before installing? [y/N]') -match '^(y|yes)$' }
    }

    if ($doUninstall) {
        if (-not (Test-Path -LiteralPath $uninstallScript)) { throw "Uninstall script not found: $uninstallScript" }
        LogInfo "Running uninstall: $uninstallScript" -ForegroundColor Yellow
        & $uninstallScript -WhatIf:$WhatIf
    }
    else {
        LogInfo 'Skipping uninstall.'
    }

    # 2. Environment variable (after uninstall, which removes CLAUDE_* user variables)
    if ($WhatIf) {
        LogInfo "WhatIf: would set user env var CLAUDE_CONFIG_DIR = $claudeHome"
    }
    else {
        SetUserEnvVarIfChanged -Name 'CLAUDE_CONFIG_DIR' -Value $claudeHome
    }

    # 3. Folders, then junctions and symbolic links into the private repo
    if (-not $WhatIf) {
        EnsureDirectory -Path $claudeHome
        foreach ($folder in $scopeFolders.Values) { EnsureDirectory -Path $folder }
    }

    $linkFailures = 0
    foreach ($item in $links) {
        if (-not (Set-ClaudeLink -Item $item)) { $linkFailures++ }
    }
    if ($linkFailures -gt 0) { throw "$linkFailures link step(s) failed. Nothing was installed." }

    # 3b. ~\.claude -> ClaudeHome. Other applications assume this path and ignore CLAUDE_CONFIG_DIR.
    $homeStatus = Get-RedirectPath -Source $homeClaude -Destination $claudeHome
    if ($homeStatus.IsCorrect -and $homeStatus.TargetExists) {
        LogInfo "Already linked, skipping: $homeClaude"
    }
    else {
        $r = Set-RedirectPath -Source $homeClaude -Destination $claudeHome -LinkType Junction `
            -BackupSource -PassThru -WhatIf:$WhatIf
        if (-not ($r -and $r.Success)) { throw "Could not link $homeClaude to $claudeHome. Nothing was installed." }
    }

    # 4. Router: OmniRoute (default) or Anthropic. Needs settings.local.json linked first.
    Set-ClaudeRouter

    # 5. Install (or update) with winget
    $install = Install-WingetPackage -Id $wingetId -Unattended -IfInstalled Update -WhatIf:$WhatIf
    if (-not $install.Success) { throw "winget install of $wingetId failed (action: $($install.Action))." }

    # 6. Verify
    if (-not $WhatIf) {
        $env:Path = [Environment]::GetEnvironmentVariable('Path', 'Machine') + ';' +
                    [Environment]::GetEnvironmentVariable('Path', 'User')

        if (Test-CommandAvailable 'claude') {
            Invoke-NativeCommand { claude --version }
        }
        else {
            LogWarning 'claude is not on PATH in this session. Open a new terminal and run: claude --version'
        }
    }

    LogInfo "=== Script Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode" -ForegroundColor Yellow
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
