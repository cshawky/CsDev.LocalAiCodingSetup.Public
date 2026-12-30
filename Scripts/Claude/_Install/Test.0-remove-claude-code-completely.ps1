#Requires -Version 5.1
<#
.SYNOPSIS
    Read-only check that Claude Code is fully removed (run after 0-remove-claude-code-completely.ps1).

.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-10-12
    Last Modified:  2026-10-12
#>

[CmdletBinding()]
param()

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

$pass = 0; $fail = 0
function Assert-Check {
    param([string]$Name, [bool]$Condition)
    if ($Condition) { $script:pass++; LogInfo "PASS: $Name" -ForegroundColor Green }
    else            { $script:fail++; LogError "FAIL: $Name" }
}

LogInfo "=== Testing Claude Code removal ===" -ForegroundColor Cyan

foreach ($p in $paths) { Assert-Check "Absent: $p" (-not (Get-RedirectItem -Path $p)) }

$envLeft = @([Environment]::GetEnvironmentVariables('User').Keys | Where-Object { $_ -like 'CLAUDE_*' -or $_ -like 'ANTHROPIC_*' })
Assert-Check "No CLAUDE_*/ANTHROPIC_* user env vars $($envLeft -join ',')" ($envLeft.Count -eq 0)

$creds = @(cmdkey /list 2>$null | Where-Object { $_ -match 'Target:.*(claude|anthropic)' })
Assert-Check 'No stored Claude credentials' ($creds.Count -eq 0)

if (Test-CommandAvailable 'winget') {
    Assert-Check 'winget package not installed' (-not (Test-WingetInstalled -Id 'Anthropic.ClaudeCode'))
}
if (Test-CommandAvailable 'npm') {
    $npm = (npm ls -g --depth=0 '@anthropic-ai/claude-code' 2>$null | Out-String)
    Assert-Check 'npm package not installed' ($npm -notmatch 'claude-code')
}
Assert-Check 'claude command not on PATH' (-not (Test-CommandAvailable 'claude'))

LogInfo "=== Passed: $pass  Failed: $fail ===" -ForegroundColor $(if ($fail) { 'Red' } else { 'Green' })
exit $(if ($fail) { 1 } else { 0 })
