#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for CsLib.Process.ps1 (find, confirm and stop processes by executable path).

.DESCRIPTION
    Copies PING.EXE into temporary folders under $CsDev_Temp, runs the copies and
    checks discovery, root matching, confirmation, stop and the safety refusals.
    Read-Host is mocked, so there are no prompts. Only processes started by this
    script are stopped. No elevation needed. Copies and folders are removed at the end.

    Exit code: 0 = all checks passed, 1 = at least one failed.

.PARAMETER Quiet
    Suppress PASS lines on the console (they still go to the log file).

.PARAMETER ProcessPath
    Optional path to a CsLib.Process.ps1 to test instead of the deployed one.

.EXAMPLE
    .\Test.CsLib.Process.ps1
    .\Test.CsLib.Process.ps1 -ProcessPath C:\Dev\Temp\CsLib.Process.ps1 -Quiet

.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-12-28
    Last Modified:  2026-12-28
    Changes:        1.0.0 Initial version
    Test script:    This is a test script
#>

[CmdletBinding()]
param(
    [switch]$Quiet,
    [string]$ProcessPath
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

if ($ProcessPath) {
    if (-not (Test-Path -LiteralPath $ProcessPath -PathType Leaf)) {
        LogError "ProcessPath not found: $ProcessPath"
        exit 1
    }
    . $ProcessPath
    LogInfo "Testing: $ProcessPath" -ForegroundColor Yellow
}

#region Test framework
#-------------------------------------------------------------------------------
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

function Test-Throws {
    param([Parameter(Mandatory)][scriptblock]$Script)

    try { & $Script | Out-Null; $false } catch { $true }
}
#endregion Test framework

#region Setup
#-------------------------------------------------------------------------------
$testRoot  = Join-Path $CsDev_Temp "Test.CsLib.Process_$PID"
$rootA     = Join-Path $testRoot 'app'
$rootB     = Join-Path $testRoot 'app-other'    # Shares the 'app' prefix on purpose
$started   = [System.Collections.Generic.List[System.Diagnostics.Process]]::new()
$script:Answer  = 'n'
$script:Prompts = 0

# Mock: functions take precedence over cmdlets
function Read-Host {
    param($Prompt)
    $script:Prompts++
    $script:Answer
}

function Start-TestProcess {
    param([Parameter(Mandatory)][string]$Folder)

    [void][IO.Directory]::CreateDirectory($Folder)
    $exe = Join-Path $Folder 'PING.EXE'
    Copy-Item -LiteralPath (Join-Path $env:SystemRoot 'System32\PING.EXE') -Destination $exe -Force
    $process = Start-Process -FilePath $exe -ArgumentList '-n', '120', '127.0.0.1' -WindowStyle Hidden -PassThru
    $started.Add($process)
    Start-Sleep -Milliseconds 500
    $process
}
#endregion Setup

try {
    $procA = Start-TestProcess $rootA
    $procB = Start-TestProcess $rootB
    Assert-Check 'Test processes are running' (-not $procA.HasExited -and -not $procB.HasExited)

    #---------------------------------------------------------------------------
    LogInfo '=== Get-CsProcessByExecutableRoot ===' -ForegroundColor Cyan
    $found = @(Get-CsProcessByExecutableRoot -PathRoot $rootA -Quiet)
    Assert-Check 'Finds the process under the root' ($found.Count -eq 1 -and $found[0].ProcessId -eq $procA.Id)
    Assert-Check 'Sibling folder with the same prefix is excluded' (@($found | Where-Object { $_.ProcessId -eq $procB.Id }).Count -eq 0)
    Assert-Check 'Trailing backslash is accepted' (@(Get-CsProcessByExecutableRoot -PathRoot "$rootA\" -Quiet).Count -eq 1)
    Assert-Check 'Exact executable path is accepted' (@(Get-CsProcessByExecutableRoot -PathRoot (Join-Path $rootA 'PING.EXE') -Quiet).Count -eq 1)
    Assert-Check 'Duplicate roots give no duplicates' (@(Get-CsProcessByExecutableRoot -PathRoot $rootA, $rootA -Quiet).Count -eq 1)
    Assert-Check 'Two roots find both' (@(Get-CsProcessByExecutableRoot -PathRoot $rootA, $rootB -Quiet).Count -eq 2)
    Assert-Check 'Blank root throws' (Test-Throws { Get-CsProcessByExecutableRoot -PathRoot ' ' })

    #---------------------------------------------------------------------------
    LogInfo '=== Confirm-CsProcessStop ===' -ForegroundColor Cyan
    foreach ($case in @(@('y', $true), @('YES', $true), @(' y ', $true), @('', $false), @('n', $false), @('yess', $false))) {
        $script:Answer = $case[0]
        Assert-Check "Answer '$($case[0])' returns $($case[1])" ((Confirm-CsProcessStop -Process $found) -eq $case[1])
    }

    #---------------------------------------------------------------------------
    LogInfo '=== Safety refusals ===' -ForegroundColor Cyan
    $self = [pscustomobject]@{ ProcessId = [uint32]$PID; ParentProcessId = 0; ExecutablePath = 'x'; CreationDate = $null }
    Assert-Check 'Refuses to stop the current process' (Test-Throws { Stop-CsProcessList -Process $self -Quiet })

    $wrong = $found[0].PSObject.Copy()
    $wrong.ExecutablePath = Join-Path $rootB 'PING.EXE'
    Assert-Check 'Refuses a changed process identity' (Test-Throws { Stop-CsProcessList -Process $wrong -Quiet })
    Assert-Check 'Process survives the refusal' (-not $procA.HasExited)

    #---------------------------------------------------------------------------
    LogInfo '=== Request-CsProcessStopByExecutableRoot ===' -ForegroundColor Cyan
    $script:Answer = 'n'
    Assert-Check 'Declined request throws' (Test-Throws { Request-CsProcessStopByExecutableRoot -PathRoot $rootA -Quiet })
    Assert-Check 'Declined request leaves the process running' (-not $procA.HasExited)

    $script:Answer = 'y'
    Request-CsProcessStopByExecutableRoot -PathRoot $rootA -Quiet
    Assert-Check 'Accepted request stops the process' $procA.WaitForExit(5000)
    Assert-Check 'Other process is untouched' (-not $procB.HasExited)

    $script:Prompts = 0
    Request-CsProcessStopByExecutableRoot -PathRoot $rootA -Quiet
    Assert-Check 'No matching process: no prompt' ($script:Prompts -eq 0)

    Assert-Check 'Already exited process is not an error' (-not (Test-Throws { Stop-CsProcessList -Process $found -Quiet }))
}
catch {
    Assert-Check 'No unexpected exception' $false $_.Exception.Message
    LogException 'Test run failed' -ErrorRecord $_
}
finally {
    Remove-Item -LiteralPath 'Function:\Read-Host' -ErrorAction SilentlyContinue
    foreach ($process in $started) {
        if (-not $process.HasExited) {
            $process.Kill()
            [void]$process.WaitForExit(5000)
        }
    }
    if (Test-Path -LiteralPath $testRoot) {
        Remove-Item -LiteralPath $testRoot -Recurse -Force -ErrorAction SilentlyContinue
    }
}

#-------------------------------------------------------------------------------
# Summary
#-------------------------------------------------------------------------------
LogInfo '=== Summary ===' -ForegroundColor Cyan
LogInfo ('Passed: {0}   Failed: {1}' -f $script:PassCount, $script:FailCount)

foreach ($failure in $script:Failures) {
    LogError "  FAILED: $failure"
}

$scriptLeaf = Split-Path -Path $PSCommandPath -Leaf

if ($script:FailCount -gt 0) {
    LogError "$scriptLeaf finished with $($script:FailCount) failure(s). Log: $Logfile"
    exit 1
}

LogInfo "$scriptLeaf finished: all checks passed" -ForegroundColor Green
exit 0

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
