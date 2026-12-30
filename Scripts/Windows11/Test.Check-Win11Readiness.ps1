#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for Check-Win11Readiness.ps1.

.DESCRIPTION
    Static checks (syntax, managed include, no state-changing cmdlets, log functions only)
    plus, when elevated, a live run of the script in a child process.
    Changes nothing. Exit code: 0 = all passed, 1 = at least one failed.

.PARAMETER Quiet
    Suppress PASS lines on the console.

.EXAMPLE
    .\Test.Check-Win11Readiness.ps1

.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-11-08
    Last Modified:  2026-11-08
    Changes:        1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [switch]$Quiet
)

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

$script:PassCount = 0
$script:FailCount = 0
$script:Failures  = [System.Collections.Generic.List[string]]::new()

function Assert-Check {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][bool]$Condition,
        [string]$Detail = ''
    )
    if ($Condition) {
        $script:PassCount++
        LogInfo "PASS  $Name" -ForegroundColor Green -Quiet:$Quiet
        return
    }
    $script:FailCount++
    $script:Failures.Add($Name)
    $line = "FAIL  $Name"
    if ($Detail) { $line += "  ($Detail)" }
    LogError $line
}

$target = Join-Path $PSScriptRoot 'Check-Win11Readiness.ps1'
LogInfo '=== Test.Check-Win11Readiness ===' -ForegroundColor Cyan

#region Static
LogInfo '--- Static ---' -ForegroundColor Cyan
Assert-Check 'Target script exists' (Test-Path -LiteralPath $target -PathType Leaf) $target

if (Test-Path -LiteralPath $target -PathType Leaf) {
    $tokens = $null; $errors = $null
    $ast = [System.Management.Automation.Language.Parser]::ParseFile($target, [ref]$tokens, [ref]$errors)
    Assert-Check 'Parses without syntax errors' ($errors.Count -eq 0) "$($errors.Count) error(s)"

    $text = Get-Content -LiteralPath $target -Raw
    Assert-Check 'Has managed CsLib include region' ($text.Contains('#region MANAGED: Managed-Include-CsLib.All-Modules.ps1'))
    Assert-Check 'Requires administrator (checked in script)' ($text -match 'Test-IsAdmin')
    Assert-Check 'Uses LogInfo/LogWarning/LogError, not Write-Host' (
        $text -match 'LogInfo' -and $text -match 'LogWarning' -and $text -match 'LogError' -and $text -notmatch 'Write-Host')

    $cmds = $ast.FindAll({ param($n) $n -is [System.Management.Automation.Language.CommandAst] }, $true) |
        ForEach-Object { $_.GetCommandName() } | Where-Object { $_ }
    $mutating = @($cmds | Where-Object { $_ -match '^(Set|Remove|New|Suspend|Resume|Enable|Disable|Install|Uninstall|Start|Stop|Restart)-' } | Sort-Object -Unique)
    Assert-Check 'No state-changing cmdlets (read-only)' ($mutating.Count -eq 0) ($mutating -join ', ')

    foreach ($name in 'OS', 'SecureBoot', 'TPM', 'DiskStyle', 'CPU', 'RAM', 'FreeSpaceC', 'BitLocker', 'Activation', 'Domain', 'PendingReboot') {
        Assert-Check "Defines check: $name" ($text.Contains("'$name'"))
    }
}
#endregion Static

#region Live run
LogInfo '--- Live run ---' -ForegroundColor Cyan
if (-not (Test-IsAdmin)) {
    LogWarning 'Not elevated: live run skipped.'
}
elseif (Test-Path -LiteralPath $target -PathType Leaf) {
    $out  = & powershell.exe -NoProfile -ExecutionPolicy Bypass -File $target 2>&1 | Out-String
    $code = $LASTEXITCODE
    Assert-Check 'Exit code is 0 or 1' ($code -in 0, 1) "got $code"
    foreach ($name in 'OS', 'SecureBoot', 'TPM', 'DiskStyle', 'FreeSpaceC', 'PendingReboot') {
        Assert-Check "Output reports $name" ($out -match "(PASS|WARN|FAIL)\s+$name\b")
    }
    Assert-Check 'No unhandled error in output' ($out -notmatch 'An error occurred')
    Assert-Check 'Exit code matches FAIL lines' (($code -eq 1) -eq ($out -match 'FAIL\s'))
}
#endregion Live run

LogInfo '=== Summary ===' -ForegroundColor Cyan
LogInfo ('Passed: {0}   Failed: {1}' -f $script:PassCount, $script:FailCount)
foreach ($f in $script:Failures) { LogError "  FAILED: $f" }

$leaf = Split-Path -Path $PSCommandPath -Leaf
if ($script:FailCount -gt 0) {
    LogError "$leaf finished with $($script:FailCount) failure(s)."
    exit 1
}
LogInfo "$leaf finished: all checks passed" -ForegroundColor Green
exit 0

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
