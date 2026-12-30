#Requires -Version 5.1
<#
.SYNOPSIS
    Read-only checks for 1-install-claude-code.ps1 results. Changes nothing.

.DESCRIPTION
    Verifies CLAUDE_CONFIG_DIR, private repo folders, every redirect, the router settings,
    and the claude command. Keep the $links table in step with 1-install-claude-code.ps1.

.PARAMETER Router
    The router the install was run with: OmniRoute (default) or Anthropic.

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-10-12
    Last Modified:  2026-10-13
    Changes:        1.1.0 Adds router checks (-Router)
                    1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [ValidateSet('OmniRoute', 'Anthropic')]
    [string]$Router = 'OmniRoute'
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

$claudeHome    = Join-Path $AgentBase 'ClaudeHome'
$claudePrivate = Join-Path $PrivatePath 'Claude'
$scopeFolders  = @{
    Shared   = Join-Path $claudePrivate '~Shared'
    Computer = Join-Path $claudePrivate $computer
    Local    = Join-Path $claudePrivate '~Local'
}
$links = @(
    @{ Scope = 'Shared';   Name = 'settings.json';       Type = 'SymbolicLink' }
    @{ Scope = 'Shared';   Name = 'CLAUDE.md';           Type = 'SymbolicLink' }
    @{ Scope = 'Shared';   Name = 'agents';              Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'commands';            Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'skills';              Type = 'Junction' }
    @{ Scope = 'Shared';   Name = 'hooks';               Type = 'Junction' }
    @{ Scope = 'Computer'; Name = '.claude.json';        Type = 'SymbolicLink' }
    @{ Scope = 'Computer'; Name = 'history.jsonl';       Type = 'SymbolicLink' }
    @{ Scope = 'Computer'; Name = 'projects';            Type = 'Junction' }
    @{ Scope = 'Computer'; Name = 'plugins';             Type = 'Junction' }
    @{ Scope = 'Local';    Name = 'settings.local.json'; Type = 'SymbolicLink' }
)

$pass = 0; $fail = 0
function Assert-Check {
    param([string]$Name, [bool]$Condition, [string]$Detail = '')
    if ($Condition) { $script:pass++; LogInfo "PASS: $Name" -ForegroundColor Green }
    else            { $script:fail++; LogError "FAIL: $Name $Detail" }
}

LogInfo "=== Testing Claude Code install (router: $Router) ===" -ForegroundColor Cyan

# Environment
$userEnv = [Environment]::GetEnvironmentVariable('CLAUDE_CONFIG_DIR', 'User')
Assert-Check 'CLAUDE_CONFIG_DIR (user) set' ($userEnv -eq $claudeHome) "(found '$userEnv', expected '$claudeHome')"

# Folders
Assert-Check 'ClaudeHome exists' (Test-Path -LiteralPath $claudeHome -PathType Container)
foreach ($key in $scopeFolders.Keys) {
    Assert-Check "Private folder ($key)" (Test-Path -LiteralPath $scopeFolders[$key] -PathType Container) $scopeFolders[$key]
}

# Links
foreach ($item in $links) {
    $src    = Join-Path $claudeHome $item.Name
    $dst    = Join-Path $scopeFolders[$item.Scope] $item.Name
    $status = Get-RedirectPath -Source $src -Destination $dst
    Assert-Check "Link $($item.Name) -> $($item.Scope)" ($status.IsCorrect -and $status.TargetExists -and $status.LinkType -eq $item.Type) `
        "(exists=$($status.Exists) type=$($status.LinkType) target=$($status.Target))"
}

# ~\.claude junction (other applications assume this path)
$homeClaude = Join-Path $env:USERPROFILE '.claude'
$homeStatus = Get-RedirectPath -Source $homeClaude -Destination $claudeHome
Assert-Check '~\.claude junction -> ClaudeHome' ($homeStatus.IsCorrect -and $homeStatus.TargetExists -and $homeStatus.LinkType -eq 'Junction') `
    "(exists=$($homeStatus.Exists) type=$($homeStatus.LinkType) target=$($homeStatus.Target))"

# Router (token value is never read or logged, only whether it is set)
$localFile = Join-Path $claudeHome 'settings.local.json'
$envBlock  = $null
if (Test-Path -LiteralPath $localFile) {
    $envBlock = (Get-Content -LiteralPath $localFile -Raw | ConvertFrom-Json).env
}
$hasUrl = [bool]($envBlock -and $envBlock.PSObject.Properties['ANTHROPIC_BASE_URL'])

if ($Router -eq 'OmniRoute') {
    Assert-Check 'ANTHROPIC_BASE_URL set in settings.local.json' $hasUrl
    if ($hasUrl) { LogInfo "Base URL: $($envBlock.ANTHROPIC_BASE_URL)" }
    Assert-Check 'ANTHROPIC_AUTH_TOKEN (user) set' ([bool][Environment]::GetEnvironmentVariable('ANTHROPIC_AUTH_TOKEN', 'User'))
}
else {
    Assert-Check 'No ANTHROPIC_BASE_URL in settings.local.json' (-not $hasUrl)
    Assert-Check 'No ANTHROPIC_BASE_URL user env var' (-not [Environment]::GetEnvironmentVariable('ANTHROPIC_BASE_URL', 'User'))
}

# Install
Assert-Check 'claude command on PATH' (Test-CommandAvailable 'claude')
if (Test-CommandAvailable 'claude') {
    $version = (& claude --version 2>&1 | Out-String).Trim()
    Assert-Check 'claude --version runs' ($LASTEXITCODE -eq 0) $version
    LogInfo "Version: $version"
}

LogInfo "=== Passed: $pass  Failed: $fail ===" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
exit $(if ($fail) { 1 } else { 0 })
