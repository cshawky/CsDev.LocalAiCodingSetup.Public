#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for CsLib.Elevation.ps1 (RunAsAdmin, Start-ElevatedScript and its helpers).

.DESCRIPTION
    Start-Process, Test-IsAdmin, LogError and LogException are replaced by mocks, so no UAC
    prompt appears and nothing is launched. Checks literal/argument conversion, the launch
    parameters, the decoded elevated command, exit-code pass-through, UAC decline, missing
    script, already-elevated refusal and -WhatIf. Expected error paths are captured and
    asserted on instead of being shown, so red ERROR lines in the output mean a real problem.

    The real functions are restored at the end, so dot-sourcing this script is safe.
    Running it with & (not dot-sourced) is still recommended, as it ends with exit.

    Exit code: 0 = all checks passed, 1 = at least one failed.

.PARAMETER Quiet
    Suppress PASS lines on the console (they still go to the log file).

.PARAMETER ElevationPath
    Optional path to a CsLib.Elevation.ps1 to test instead of the deployed one, e.g. a
    reviewed copy in C:\Dev\Temp.

.EXAMPLE
    .\Test.CsLib.Elevation.ps1
    .\Test.CsLib.Elevation.ps1 -ElevationPath C:\Dev\Temp\CsLib.Elevation.ps1 -Quiet

.NOTES
    Version:        1.1.1
    Author:         CShawky
    Created:        2026-11-07
    Last Modified:  2026-11-25
    Changes:        1.1.1 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.0 Expected errors are captured and asserted, not displayed. Real
                          Test-IsAdmin/LogError/LogException restored at the end (they were
                          lost from the session when the script was dot-sourced).
                    1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [switch]$Quiet,
    [string]$ElevationPath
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

# Check before changing anything: the file to test must exist.
if ($ElevationPath) {
    if (-not (Test-Path -LiteralPath $ElevationPath -PathType Leaf)) {
        LogError "ElevationPath not found: $ElevationPath"
        exit 1
    }

    . $ElevationPath
    LogInfo "Testing: $ElevationPath" -ForegroundColor Yellow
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

LogInfo '=== Test.CsLib.Elevation ===' -ForegroundColor Cyan

#region Loaded
#-------------------------------------------------------------------------------
LogInfo '--- Loaded ---' -ForegroundColor Cyan

foreach ($command in 'RunAsAdmin', 'Start-ElevatedScript', 'ConvertTo-CsPsLiteral', 'ConvertTo-CsArgumentText') {
    Assert-Check "Function loaded: $command" ([bool](Get-Command $command -ErrorAction SilentlyContinue))
}

Assert-Check 'Test-IsAdmin returns a boolean' ((Test-IsAdmin) -is [bool])
#endregion Loaded

#region Literals and arguments
#-------------------------------------------------------------------------------
LogInfo '--- Literals and arguments ---' -ForegroundColor Cyan

$sq = [string][char]0x2019   # curly apostrophe

Assert-Check 'Literal: plain string'          ((ConvertTo-CsPsLiteral 'abc') -eq "'abc'")
Assert-Check 'Literal: apostrophe doubled'    ((ConvertTo-CsPsLiteral "it's") -eq "'it''s'")
Assert-Check 'Literal: curly quote doubled'   ((ConvertTo-CsPsLiteral "it${sq}s") -eq "'it${sq}${sq}s'")
Assert-Check 'Literal: empty string'          ((ConvertTo-CsPsLiteral '') -eq "''")
Assert-Check 'Literal: null, bool, number'    ((ConvertTo-CsPsLiteral $null) -eq '$null' -and (ConvertTo-CsPsLiteral $true) -eq '$true' -and (ConvertTo-CsPsLiteral 5) -eq '5')
Assert-Check 'Literal: array'                 ((ConvertTo-CsPsLiteral @('a', 'b')) -eq "'a','b'")
Assert-Check 'Literal: empty array'           ((ConvertTo-CsPsLiteral @()) -eq '@()')
Assert-Check 'Literal: hashtable is rejected' (Test-Throws { ConvertTo-CsPsLiteral @{ a = 1 } })

$text = ConvertTo-CsArgumentText -BoundParameters @{
    Quiet = [switch]$true
    Off   = [switch]$false
    Name  = 'x y'
    Count = 3
    Flag  = $false
    Skip  = $null
}
Assert-Check 'Argument text: sorted, switches, bools, quoting, nulls skipped' ($text -eq "-Count 3 -Flag:`$false -Name 'x y' -Off:`$false -Quiet") $text
Assert-Check 'Argument text: empty input gives empty string' ((ConvertTo-CsArgumentText -BoundParameters @{}) -eq '')
Assert-Check 'Argument text: invalid name is rejected' (Test-Throws { ConvertTo-CsArgumentText -BoundParameters @{ 'bad name' = 1 } })
#endregion Literals and arguments

#region Start-ElevatedScript (mocked)
#-------------------------------------------------------------------------------
LogInfo '--- Start-ElevatedScript ---' -ForegroundColor Cyan

# Functions take precedence over the cmdlet and the library function of the same name.
# The real functions are saved here and put back at the end.
$script:RealTestIsAdmin  = (Get-Command Test-IsAdmin -CommandType Function).ScriptBlock
$script:RealLogError     = (Get-Command LogError     -CommandType Function).ScriptBlock
$script:RealLogException = (Get-Command LogException -CommandType Function).ScriptBlock

$script:MockAdmin  = $false
$script:MockExit   = 0
$script:MockThrow  = $null
$script:SpCalls    = [System.Collections.Generic.List[hashtable]]::new()
$script:CaptureLog = $false
$script:Captured   = [System.Collections.Generic.List[string]]::new()

# While $CaptureLog is set, errors are recorded (and asserted on) instead of shown, so the
# expected error paths do not look like test failures. Otherwise they pass through.
function LogError {
    [CmdletBinding()]
    param([Parameter(Position = 0)][AllowEmptyString()][string]$Message, [System.ConsoleColor]$ForegroundColor, [switch]$Quiet)

    if ($script:CaptureLog) { $script:Captured.Add("ERROR: $Message"); return }
    & $script:RealLogError @PSBoundParameters
}

function LogException {
    [CmdletBinding()]
    param([Parameter(Position = 0)][AllowEmptyString()][string]$Message, [System.Management.Automation.ErrorRecord]$ErrorRecord, [System.ConsoleColor]$ForegroundColor, [switch]$Show)

    if ($script:CaptureLog) { $script:Captured.Add("EXCEPTION: $Message | $($ErrorRecord.Exception.Message)"); return }
    & $script:RealLogException @PSBoundParameters
}

function Test-IsAdmin { $script:MockAdmin }

function Start-Process {
    [CmdletBinding()]
    param($FilePath, $ArgumentList, $Verb, [switch]$Wait, [switch]$PassThru)

    $script:SpCalls.Add(@{ FilePath = $FilePath; ArgumentList = @($ArgumentList); Verb = $Verb; Wait = [bool]$Wait; PassThru = [bool]$PassThru })

    if ($script:MockThrow) { throw $script:MockThrow }

    [PSCustomObject]@{ ExitCode = $script:MockExit }
}

function Get-DecodedCommand {
    param([hashtable]$Call)

    $i = [array]::IndexOf($Call.ArgumentList, '-EncodedCommand')
    [Text.Encoding]::Unicode.GetString([Convert]::FromBase64String($Call.ArgumentList[$i + 1]))
}

$target = $PSCommandPath

# Already elevated: refuse
$script:MockAdmin = $true
Assert-Check 'Already elevated: throws instead of relaunching' (Test-Throws { Start-ElevatedScript -ScriptPath $target })

# RunAsAdmin while elevated: returns nothing, launches nothing. (The relaunch path calls
# exit, so it cannot run inside this test; Start-ElevatedScript covers what it calls.)
$script:SpCalls.Clear()
$out = @(RunAsAdmin)
Assert-Check 'RunAsAdmin when elevated: no output, nothing launched' ($out.Count -eq 0 -and $script:SpCalls.Count -eq 0)
$script:MockAdmin = $false

# Missing script
$script:SpCalls.Clear()
$script:Captured.Clear(); $script:CaptureLog = $true
$code = Start-ElevatedScript -ScriptPath (Join-Path $env:TEMP "missing-$([guid]::NewGuid().ToString('N')).ps1")
$script:CaptureLog = $false
Assert-Check 'Missing script: returns 1, nothing launched' ($code -eq 1 -and $script:SpCalls.Count -eq 0)
Assert-Check 'Missing script: error is logged' (($script:Captured -join '|') -match 'script not found') ($script:Captured -join '|')

if ([Environment]::UserInteractive) {

    # -WhatIf (PowerShell prints one "What if:" line; that is expected)
    $script:SpCalls.Clear()
    $code = Start-ElevatedScript -ScriptPath $target -WhatIf
    Assert-Check '-WhatIf: returns 0, nothing launched' ($code -eq 0 -and $script:SpCalls.Count -eq 0)

    # Normal run, exit code passed through
    $script:SpCalls.Clear()
    $script:MockExit = 7
    $code = Start-ElevatedScript -ScriptPath $target -BoundParameters @{ Quiet = [switch]$true; Name = "it's" }
    $call = if ($script:SpCalls.Count -eq 1) { $script:SpCalls[0] } else { @{ ArgumentList = @(); Verb = '' } }
    $cmd  = if ($script:SpCalls.Count -eq 1) { Get-DecodedCommand $call } else { '' }

    Assert-Check 'Elevated exit code is returned'              ($code -eq 7) "got $code"
    Assert-Check 'Start-Process: -Verb RunAs, -Wait, -PassThru' ($script:SpCalls.Count -eq 1 -and $call.Verb -eq 'RunAs' -and $call.Wait -and $call.PassThru)
    Assert-Check 'Launch host is pwsh or powershell'            ([IO.Path]::GetFileName($call.FilePath) -match '^(pwsh|powershell)\.exe$') $call.FilePath
    Assert-Check 'Launch uses -NoProfile and -EncodedCommand'   ($call.ArgumentList -contains '-NoProfile' -and $call.ArgumentList -contains '-EncodedCommand')
    Assert-Check 'Command runs the script with its parameters'  ($cmd.Contains("& '$target' -Name 'it''s' -Quiet")) $cmd
    Assert-Check 'Command keeps the log and clears LASTEXITCODE' ($cmd.Contains('$LogAppend = $true') -and $cmd.Contains('$global:LASTEXITCODE = $null'))
    Assert-Check 'Command ends with the script exit code'       ($cmd.TrimEnd().EndsWith('exit $code'))
    Assert-Check 'No pause without -KeepOpen'                   (-not $cmd.Contains('Read-Host'))

    # -KeepOpen
    $script:SpCalls.Clear()
    $script:MockExit = 0
    $code = Start-ElevatedScript -ScriptPath $target -KeepOpen
    $cmd  = if ($script:SpCalls.Count -eq 1) { Get-DecodedCommand $script:SpCalls[0] } else { '' }
    Assert-Check '-KeepOpen adds a pause, exit code 0 returned' ($code -eq 0 -and $cmd.Contains('Read-Host'))

    # UAC declined (Win32 error 1223)
    $script:SpCalls.Clear()
    $script:Captured.Clear(); $script:CaptureLog = $true
    $script:MockThrow = [System.ComponentModel.Win32Exception]::new(1223)
    $code = Start-ElevatedScript -ScriptPath $target
    $script:CaptureLog = $false
    Assert-Check 'UAC declined returns 1223' ($code -eq 1223) "got $code"
    Assert-Check 'UAC declined: error is logged' (($script:Captured -join '|') -match 'declined') ($script:Captured -join '|')

    # Other launch failure
    $script:Captured.Clear(); $script:CaptureLog = $true
    $script:MockThrow = [System.InvalidOperationException]::new('boom')
    $code = Start-ElevatedScript -ScriptPath $target
    $script:CaptureLog = $false
    Assert-Check 'Other launch failure returns 1' ($code -eq 1) "got $code"
    Assert-Check 'Other launch failure: exception is logged' (($script:Captured -join '|') -match 'boom') ($script:Captured -join '|')
    $script:MockThrow = $null
}
else {
    LogWarning 'Session is not interactive: launch checks skipped.'
}

# Put the real functions back (the mocks are only for this test).
$script:CaptureLog = $false
Remove-Item -Path 'Function:\Start-Process' -ErrorAction SilentlyContinue
Set-Item -Path 'Function:\Test-IsAdmin' -Value $script:RealTestIsAdmin
Set-Item -Path 'Function:\LogError'     -Value $script:RealLogError
Set-Item -Path 'Function:\LogException' -Value $script:RealLogException
#endregion Start-ElevatedScript (mocked)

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
    LogError "$scriptLeaf finished with $($script:FailCount) failure(s). Log: $logfile"
    exit 1
}

LogInfo "$scriptLeaf finished: all checks passed" -ForegroundColor Green
exit 0

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
