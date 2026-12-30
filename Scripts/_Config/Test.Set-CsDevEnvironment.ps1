#Requires -Version 5.1
<#
.SYNOPSIS
    Non-destructive regression checks for 1-0a-set-environment-v1.2.2.ps1.
.DESCRIPTION
    Uses PowerShell AST checks and a guarded child process. No registry values are modified.
    Uses CsLib logging and the PASS/FAIL/EXPECTED pattern from the supplied test templates.
.PARAMETER TargetPath
    Path to the main setup script. Defaults to the sibling _Install folder.
.PARAMETER Quiet
    Suppress PASS messages in console where supported by CsLib.
.NOTES
    Version: 1.1.0
    Author: CShawky
    Last Modified: 2026-12-29
    Changes: Updated checks for backup, rollback, cleanup, guard and WhatIf.
#>
[CmdletBinding()]
param(
    [string]$TargetPath=(Join-Path $PSScriptRoot '..\_Install\1-0a-set-environment-v1.2.2.ps1'),
    [switch]$Quiet
)
$ErrorActionPreference='Stop'
$includePath=Join-Path (Join-Path $PSScriptRoot '..\_Include') 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $includePath -PathType Leaf)) {
    Write-Error "Required CsLib missing: $includePath"
    exit 1
}
$savedWhatIf=$WhatIfPreference
try { $WhatIfPreference=$false; . $includePath }
finally { $WhatIfPreference=$savedWhatIf }
$script:PassCount=0
$script:FailCount=0
$script:SkipCount=0
$script:Failures=New-Object 'System.Collections.Generic.List[string]'
function Assert-Check {
    param([string]$Name,[bool]$Condition,[string]$Detail='')
    if ($Condition) { $script:PassCount++; LogInfo "PASS  $Name" -ForegroundColor Green -Quiet:$Quiet }
    else { $script:FailCount++; [void]$script:Failures.Add($Name); LogError "FAIL  $Name : $Detail" }
}
try {
    LogInfo '=== Test.Set-CsDevEnvironment ===' -ForegroundColor Cyan
    if (-not (Test-Path -LiteralPath $TargetPath -PathType Leaf)) {
        LogError "Target script not found: $TargetPath"
        exit 1
    }
    $resolved=(Resolve-Path -LiteralPath $TargetPath).Path
    LogInfo "Testing: $resolved"
    $tokens=$null; $parseErrors=$null
    $ast=[System.Management.Automation.Language.Parser]::ParseFile($resolved,[ref]$tokens,[ref]$parseErrors)
    Assert-Check 'Target parses without errors' ($parseErrors.Count -eq 0) ($parseErrors -join '; ')
    $source=[IO.File]::ReadAllText($resolved)
    Assert-Check 'Machine scope writes present' ($source.Contains("'Machine')") -and $source.Contains('SetEnvironmentVariable($name,$vars[$name],''Machine'')'))
    Assert-Check 'Machine PATH registry targeted' ($source.Contains('LocalMachine.OpenSubKey') -and $source.Contains('Session Manager\Environment'))
    Assert-Check 'User overrides removed' ($source.Contains('SetEnvironmentVariable($name,$null,''User'')'))
    Assert-Check 'Legacy user PATH cleanup present' ($source.Contains('Set-RawPath $userKey $newUserPath'))
    Assert-Check 'Backup before mutation' ($source.IndexOf('ConvertTo-Json -Depth 6') -ge 0 -and $source.IndexOf('ConvertTo-Json -Depth 6') -lt $source.IndexOf('$mutationStarted=$true'))
    Assert-Check 'Rollback logic present' ($source.Contains('Attempting rollback') -and $source.Contains('Set-RawPath $machineKey $backup.MachinePath'))
    Assert-Check 'TestPublic guard before mutation' ($source.IndexOf("CSDEV_TESTPUBLIC -ieq") -ge 0 -and $source.IndexOf('CSDEV_TESTPUBLIC -ieq') -lt $source.IndexOf('$mutationStarted=$true'))
    Assert-Check 'WhatIf via ShouldProcess' ($source.Contains('$PSCmdlet.ShouldProcess'))
    Assert-Check 'CsLib script-relative include' ($source.Contains("Join-Path $PSScriptRoot '..\_Include'"))
    # Guard integration: run target in a child process with the flag set, and assert no machine/user mutation.
    # Only run if the script's library path is actually available at its deployed location.
    $targetInclude=Join-Path (Join-Path (Split-Path $resolved -Parent) '..\_Include') 'CsLib.All-Modules.ps1'
    if (Test-Path -LiteralPath $targetInclude -PathType Leaf) {
        LogInfo 'EXPECTED  TestPublic guard emits LogError and exits 1.' -ForegroundColor DarkYellow
        $shell=Join-Path $PSHOME 'powershell.exe'
        $escaped=$resolved.Replace("'","''")
        $command="`$env:CSDEV_TESTPUBLIC='True'; & '$escaped'; exit `$LASTEXITCODE"
        $output=@(& $shell -NoProfile -NonInteractive -Command $command 2>&1)
        $code=$LASTEXITCODE
        Assert-Check 'TestPublic child process refuses setup' ($code -eq 1) "Exit=$code; $($output -join ' | ')"
    } else {
        LogWarning "SKIP  Guard integration: target library missing at $targetInclude"
        $script:SkipCount++
    }
} catch {
    LogError "Unexpected test exception: $($_.Exception.Message)"
    $script:FailCount++
} finally {
    LogInfo ('Passed: {0}  Failed: {1}  Skipped: {2}' -f $script:PassCount,$script:FailCount,$script:SkipCount)
    foreach ($failure in $script:Failures) { LogError "FAILED: $failure" }
    if ($script:FailCount -gt 0) { exit 1 }
    LogWarning 'SKIP  Machine mutation, multi-user cleanup, failure-injection rollback and real PATH behaviour require disposable Windows tests.'
    LogInfo 'All executed checks passed; deployment not certified.' -ForegroundColor Green
    exit 0
}
