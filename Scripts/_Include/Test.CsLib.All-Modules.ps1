#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for the CsLib.All-Modules.ps1 library: paths, logging, helpers and components.

.DESCRIPTION
    Checks that the library loads cleanly and that its main behaviours are correct:

        Environment   dev paths, no leaked variables, renamed variables, components,
                      compatibility aliases
        Logging       nothing written to the output stream, -Quiet, pipeline input,
                      exception logging, log file contents, no exit from LogInfo
        Helpers       Test-IsAdmin/IsAdmin, Test-CommandAvailable, EnsureDirectory,
                      RemoveFileObject, Invoke-NativeCommand, Get-RedirectPath

    The only things written are log lines and a scratch folder under
    <CsDev_Base>\Temp\Test-All-Modules, which is removed at the end. No system or user
    settings are changed. Run it elevated or not; administrator status is only reported.

    Exit code: 0 = all checks passed, 1 = at least one failed.

.PARAMETER Quiet
    Suppress PASS lines on the console (they still go to the log file).
    FAIL lines and the summary always display.

.EXAMPLE
    .\Test-All-Modules.ps1
    .\Test-All-Modules.ps1 -Quiet

.NOTES
    Version:        1.1.2
    Author:         CShawky
    Created:        2026-10-05
    Last Modified:  2026-11-25
    Changes:        1.1.2 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.1 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.0 Real checks replace the placeholder. Removed the non-functional
                          -WhatIf switch. Fixed the IsAdmin and LogInfo misuse.
                    1.0.0 Initial version
#>

[CmdletBinding()]
param(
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

# Capture before this script defines anything of its own.
$scriptNameLeaked = [bool](Get-Variable -Name 'scriptName' -Scope Local -ErrorAction SilentlyContinue)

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

function Get-LogText {
    Get-Content -LiteralPath $logfile -Raw -ErrorAction SilentlyContinue
}
#endregion Test framework

$token   = [guid]::NewGuid().ToString('N')
$testDir = Join-Path -Path $CsDev_Base -ChildPath 'Temp\Test-All-Modules'

LogInfo '=== Test-All-Modules ===' -ForegroundColor Cyan
LogInfo "Running as administrator: $(Test-IsAdmin)"

#region Environment
#-------------------------------------------------------------------------------
LogInfo '--- Environment ---' -ForegroundColor Cyan

Assert-Check 'CsDev_Base exists'                      (Test-Path -LiteralPath $CsDev_Base -PathType Container) $CsDev_Base
Assert-Check 'CsDev_Config exists'                    (Test-Path -LiteralPath $CsDev_Config -PathType Container) $CsDev_Config
Assert-Check 'CsDev_Scripts is <CsDev_Config>\Scripts' ($CsDev_Scripts -eq (Join-Path $CsDev_Config 'Scripts')) $CsDev_Scripts
Assert-Check 'LibraryPath holds the library'         (Test-Path -LiteralPath (Join-Path $LibraryPath 'CsLib.All-Modules.ps1')) $LibraryPath
Assert-Check 'Get-DevBasePath agrees with $CsDev_Base' ((Get-DevBasePath) -eq $CsDev_Base)
Assert-Check 'CsDev_Private is <CsDev_Base>\_Private'           ($CsDev_Private -eq (Join-Path $CsDev_Base '_Private')) $CsDev_Private
Assert-Check 'CsDev_PrivateScripts is <CsDev_Private>\Scripts' ($CsDev_PrivateScripts -eq (Join-Path $CsDev_Private 'Scripts')) $CsDev_PrivateScripts
Assert-Check 'No CsDev_* path contains a tilde'                (@(Get-Variable -Name 'CsDev_*' | Where-Object { "$($_.Value)" -match '~' }).Count -eq 0)
Assert-Check 'CsDev_Private is <CsDev_Base>\_Private'           ($CsDev_Private -eq (Join-Path $CsDev_Base '_Private')) $CsDev_Private
Assert-Check 'CsDev_PrivateScripts is <CsDev_Private>\Scripts' ($CsDev_PrivateScripts -eq (Join-Path $CsDev_Private 'Scripts')) $CsDev_PrivateScripts
Assert-Check 'No CsDev_* path contains a tilde'                (@(Get-Variable -Name 'CsDev_*' | Where-Object { "$($_.Value)" -match '~' }).Count -eq 0)
Assert-Check 'Library does not overwrite $scriptName'   (-not $scriptNameLeaked) 'a dot-sourced component still assigns $scriptName'

Assert-Check 'Colibri paths are under CsDev_Servers' (
    $Coli_Tools -eq (Join-Path $CsDev_Servers 'Colibri\repo\c\tools') -and $Coli_Bin -eq (Join-Path $CsDev_Servers 'Colibri\bin'))

foreach ($command in 'Get-RedirectPath', 'Set-RedirectPath', 'Install-Packages') {
    Assert-Check "Component function loaded: $command" ([bool](Get-Command $command -ErrorAction SilentlyContinue))
}

$aliases = @{ LogInfo = 'LogInfo'; LogWarn = 'LogWarning'; WriteInfo = 'LogInfo'; WriteWarning = 'LogWarning' }
foreach ($name in $aliases.Keys) {
    $alias = Get-Alias -Name $name -ErrorAction SilentlyContinue
    Assert-Check "Compatibility alias $name -> $($aliases[$name])" ($alias -and $alias.Definition -eq $aliases[$name])
}
#endregion Environment

#region Logging
#-------------------------------------------------------------------------------
LogInfo '--- Logging ---' -ForegroundColor Cyan

Assert-Check 'Log folder exists' (Test-Path -LiteralPath $logpath -PathType Container) $logpath
Assert-Check 'Log file exists'   (Test-Path -LiteralPath $logfile -PathType Leaf)      $logfile

# Everything here is file-only (-Quiet, or LogException's default). If LogInfo still called
# exit, the script would stop and nothing after this block would run.
$leaked = @(
    LogInfo      "probe $token" -Quiet
    LogWarning   "probe $token" -Quiet
    LogError     "probe $token" -Quiet
    LogInfo   "probe $token" -Quiet
    LogWrite     "probe $token" -Quiet
    LogException "probe $token"
)
Assert-Check 'Log functions write nothing to the output stream, LogInfo does not exit' ($leaked.Count -eq 0) "$($leaked.Count) objects leaked"

$shown  = @(LogInfo "shown $token" 6>&1)
$hidden = @(LogInfo "hidden $token" -Quiet 6>&1)
Assert-Check 'LogInfo shows on the console'          ($shown.Count -eq 1)
Assert-Check '-Quiet suppresses the console'         ($hidden.Count -eq 0)

'pipe1', 'pipe2' | LogInfo -Quiet
try { throw "boom $token" } catch { LogException 'exception probe' -ErrorRecord $_ }

# Log writes must ignore -WhatIf (a caller running with -WhatIf still needs its log).
$WhatIfPreference = $true
LogInfo "whatif $token" -Quiet
$WhatIfPreference = $false

$log = Get-LogText
Assert-Check 'Log file: INFO line'                 ($log -and $log.Contains("INFO: probe $token"))
Assert-Check 'Log file: WARNING line'              ($log -and $log.Contains("WARNING: probe $token"))
Assert-Check 'Log file: ERROR line'                ($log -and $log.Contains("ERROR: probe $token"))
Assert-Check 'Log file: -Quiet still logs'         ($log -and $log.Contains("hidden $token"))
Assert-Check 'Log file: pipeline input logged'     ($log -and $log.Contains('INFO: pipe1') -and $log.Contains('INFO: pipe2'))
Assert-Check 'Log file: exception message and type' ($log -and $log.Contains("boom $token") -and $log.Contains('RuntimeException'))
Assert-Check 'Log lines carry a timestamp'         ($log -match '\d{4}/\d{2}/\d{2} \d{2}:\d{2}:\d{2}: INFO: ')
Assert-Check 'Log file: written even under -WhatIf' ($log -and $log.Contains("INFO: whatif $token"))
#endregion Logging

#region Helpers
#-------------------------------------------------------------------------------
LogInfo '--- Helpers ---' -ForegroundColor Cyan

Assert-Check 'Test-IsAdmin returns a boolean'          ((Test-IsAdmin) -is [bool])
Assert-Check 'IsAdmin agrees with Test-IsAdmin'        ((IsAdmin) -eq (Test-IsAdmin))
Assert-Check 'Test-CommandAvailable: existing command' (Test-CommandAvailable 'Get-Date')
Assert-Check 'Test-CommandAvailable: missing command'  (-not (Test-CommandAvailable "no-such-command-$token"))

EnsureDirectory -Path $testDir
EnsureDirectory -Path $testDir
Assert-Check 'EnsureDirectory creates and is repeatable' (Test-Path -LiteralPath $testDir -PathType Container)

$file = Join-Path $testDir 'remove-me.txt'
Set-Content -LiteralPath $file -Value 'x'
$removed = @(RemoveFileObject -FilePath $file)
Assert-Check 'RemoveFileObject removes a file, returns one $true' ($removed.Count -eq 1 -and $removed[0] -eq $true -and -not (Test-Path -LiteralPath $file))

$removed = @(RemoveFileObject -FilePath $file)
Assert-Check 'RemoveFileObject on a missing file returns one $true' ($removed.Count -eq 1 -and $removed[0] -eq $true)

$code0 = Invoke-NativeCommand { cmd.exe /c exit 0 } -PassThru
$code3 = Invoke-NativeCommand { cmd.exe /c exit 3 } -PassThru
$silent = @(Invoke-NativeCommand { cmd.exe /c exit 0 })
Assert-Check 'Invoke-NativeCommand -PassThru returns exit codes' ($code0 -eq 0 -and $code3 -eq 3) "got $code0 and $code3"
Assert-Check 'Invoke-NativeCommand returns nothing without -PassThru' ($silent.Count -eq 0)

$status = Get-RedirectPath -Source (Join-Path $testDir "missing-$token")
Assert-Check 'Get-RedirectPath reports a missing path' ($status.Kind -eq 'Missing' -and -not $status.Exists)
#endregion Helpers

#region App-Install
#-------------------------------------------------------------------------------
LogInfo '--- App-Install ---' -ForegroundColor Cyan

Assert-Check 'Install-WingetPackage loaded' ([bool](Get-Command 'Install-WingetPackage' -ErrorAction SilentlyContinue))

$alias = Get-Alias -Name 'Test-Package' -ErrorAction SilentlyContinue
Assert-Check 'Test-Package kept as an alias of Install-WingetPackage' ($alias -and $alias.Definition -eq 'Install-WingetPackage')

$wingetArgs = @(Get-WingetArgs -Id 'Vendor.App' -Scope 'user')
Assert-Check 'Get-WingetArgs: exact id with scope' ($wingetArgs -contains '--exact' -and $wingetArgs -contains 'Vendor.App' -and $wingetArgs[-2] -eq '--scope' -and $wingetArgs[-1] -eq 'user')

# Expect one red "Invalid scope" line below: that is the behaviour being tested.
$bad = Install-WingetPackage -Id 'Vendor.App' -Scope 'galaxy' -Unattended
LogInfo "Deliberate failure test using $bad"
Assert-Check 'Invalid scope is rejected before winget runs' ($bad.Action -eq 'Failed' -and -not $bad.Success)

if (Test-CommandAvailable 'winget') {
    $plan = @(Install-Packages -packages @(@{ id = "Test.NoSuchPackage$token" }) -Unattended -WhatIf -PassThru)
    Assert-Check 'Install-Packages -WhatIf installs nothing' ($plan.Count -eq 1 -and $plan[0].Action -eq 'WhatIf' -and $plan[0].Success)
}
else {
    LogWarning 'winget not found: Install-Packages -WhatIf check skipped.'
}
#endregion App-Install

#-------------------------------------------------------------------------------
# Summary
#-------------------------------------------------------------------------------
Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction SilentlyContinue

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
