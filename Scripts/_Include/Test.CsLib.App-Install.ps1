#Requires -Version 5.1
<#
.SYNOPSIS
    Tests for CsLib.App-Install.ps1 (Install-Packages, Install-WingetPackage, Get-WingetArgs,
    Get-WingetUpgradeInfo).

.DESCRIPTION
    winget and Read-Host are replaced by mock functions for the whole run, so nothing is
    installed and no prompts appear (an unexpected prompt throws instead of hanging).
    Covers:

        Get-WingetArgs        optional scope and installer type
        Get-WingetUpgradeInfo Available (with versions), UpToDate, Unknown
        Install-Packages      package shapes from install scripts (Id/Scope, no installerType),
                              installer type pass-through, invalid values fail one package only,
                              unattended skip/update, update check (up to date is not offered,
                              versions shown in the prompt, -NoUpdateCheck), NoChange, failure,
                              WhatIf, missing id, interactive Abort
        Installer type change Upgrade fails with winget's "different install technology" code:
                              interactive Reinstall/Skip, unattended Failed or -AllowReinstall,
                              failed uninstall or install, PowerShell 7 host guard

    Exit code: 0 = all checks passed, 1 = at least one failed.

.PARAMETER Quiet
    Suppress PASS lines on the console (they still go to the log file).

.PARAMETER AppInstallPath
    Optional path to a CsLib.App-Install.ps1 to test instead of the deployed one, e.g. a
    reviewed copy in C:\Dev\Temp. It is dot-sourced after the standard include.

.EXAMPLE
    .\Test.CsLib.App-Install.ps1
    .\Test.CsLib.App-Install.ps1 -AppInstallPath C:\Dev\Temp\CsLib.App-Install.ps1 -Quiet

.NOTES
    Version:        1.3.0
    Author:         CShawky
    Created:        2026-11-07
    Last Modified:  2026-11-29
    Changes:        1.3.0 Show-Expected: every test that deliberately produces WARNING or ERROR
                          lines now says so first, so expected output is not mistaken for a failure.
                    1.2.2 Notes that the ERROR from the PowerShell 7 guard test is expected.
                    1.2.1 Install script check now targets 1-0c-install-pre-requisites.ps1.
                    1.2.0 Tests for the installer-type-changed reinstall (CsLib.App-Install 1.5.0);
                          mock can return a separate exit code for upgrade and uninstall.
                    1.1.1 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.0 Update-check tests; mock distinguishes the check from a real
                          upgrade; unexpected prompts throw.
                    1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [switch]$Quiet,
    [string]$AppInstallPath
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
if ($AppInstallPath) {
    if (-not (Test-Path -LiteralPath $AppInstallPath -PathType Leaf)) {
        LogError "AppInstallPath not found: $AppInstallPath"
        exit 1
    }

    . $AppInstallPath
    LogInfo "Testing: $AppInstallPath" -ForegroundColor Yellow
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
function Show-Expected {
    <# Announce that the WARNING/ERROR lines that follow are part of the test. Not hidden by -Quiet. #>
    param([Parameter(Mandatory)][string]$Text)

    LogInfo "EXPECTED  $Text" -ForegroundColor DarkYellow
}
#endregion Test framework

#region Mocks
#-------------------------------------------------------------------------------
# Functions take precedence over the winget executable and the Read-Host cmdlet.
$script:MockInstalled = @()          # ids that "winget list" reports as installed
$script:MockUpgrade   = 'Unknown'    # answer to the update check: Available, UpToDate or Unknown
$script:MockExitCode  = 0            # exit code for install/upgrade
$script:MockUpgradeExit   = $null    # exit code for upgrade only (overrides MockExitCode when set)
$script:MockUninstallExit = 0        # exit code for uninstall
$script:MockAnswers   = @()          # queued Read-Host answers
$script:LastPrompt    = ''
$script:WingetCalls   = [System.Collections.Generic.List[string]]::new()   # install / upgrade runs
$script:CheckCalls    = [System.Collections.Generic.List[string]]::new()   # "winget upgrade" update checks

function winget {
    $line = $args -join ' '

    if ($args[0] -eq 'list') {
        $id = $args[($args.IndexOf('--id')) + 1]

        # The update check is "winget list --upgrade-available": read-only, so not a recorded call
        if ($args -contains '--upgrade-available') {
            $script:CheckCalls.Add($line)

            switch ($script:MockUpgrade) {
                'Available' {
                    $global:LASTEXITCODE = 0
                    "Name         Id          Version  Available  Source`n-----------------------------------------------`nVendor App  $id  1.0.0    2.0.0      winget"
                }
                'UpToDate' {
                    $global:LASTEXITCODE = -1978335212
                    'No installed package found matching input criteria.'
                }
                default {
                    $global:LASTEXITCODE = 1
                    'Unexpected output.'
                }
            }
            return
        }

        if ($script:MockInstalled -contains $id) {
            $global:LASTEXITCODE = 0
            "Name  Id`n----  --`nMock  $id"
        }
        else {
            $global:LASTEXITCODE = 1
            'No installed package found matching input criteria.'
        }
        return
    }

    # Every install/upgrade/uninstall run is recorded. Nothing but a real run may reach here.
    $script:WingetCalls.Add($line)

    $global:LASTEXITCODE = switch ($args[0]) {
        'upgrade'   { if ($null -ne $script:MockUpgradeExit) { $script:MockUpgradeExit } else { $script:MockExitCode } }
        'uninstall' { $script:MockUninstallExit }
        default     { $script:MockExitCode }
    }
}

function Read-Host {
    param([string]$Prompt)

    $script:LastPrompt = $Prompt

    if (-not $script:MockAnswers.Count) {
        throw "Unexpected prompt: $Prompt"
    }

    $answer = $script:MockAnswers[0]
    $script:MockAnswers = @($script:MockAnswers | Select-Object -Skip 1)
    $answer
}

function Reset-Mock {
    param(
        [string[]]$Installed = @(),
        [int]$ExitCode = 0,
        [Nullable[int]]$UpgradeExit = $null,
        [int]$UninstallExit = 0,
        [string[]]$Answers = @(),
        [ValidateSet('Available', 'UpToDate', 'Unknown')][string]$Upgrade = 'Unknown'
    )

    $script:MockInstalled = $Installed
    $script:MockUpgrade   = $Upgrade
    $script:MockExitCode  = $ExitCode
    $script:MockUpgradeExit   = $UpgradeExit
    $script:MockUninstallExit = $UninstallExit
    $script:MockAnswers   = $Answers
    $script:LastPrompt    = ''
    $script:WingetCalls.Clear()
    $script:CheckCalls.Clear()
}

function Get-WingetCall { @($script:WingetCalls | Where-Object { $_ -match '^(install|upgrade) ' }) }
#endregion Mocks

LogInfo '=== Test.CsLib.App-Install ===' -ForegroundColor Cyan

#region Get-WingetArgs
#-------------------------------------------------------------------------------
LogInfo '--- Get-WingetArgs ---' -ForegroundColor Cyan

$a = @(Get-WingetArgs -Id 'Vendor.App')
Assert-Check 'No scope, no installer type: neither switch added' ($a -notcontains '--scope' -and $a -notcontains '--installer-type')

$a = @(Get-WingetArgs -Id 'Vendor.App' -Scope 'user' -InstallerType 'msi')
Assert-Check 'Scope and installer type are added' ($a -contains '--scope' -and $a -contains 'user' -and $a -contains '--installer-type' -and $a -contains 'msi')

$a = @(Get-WingetArgs -Id 'Vendor.App' -InstallerType '')
Assert-Check 'Empty installer type is not added' ($a -notcontains '--installer-type')
#endregion Get-WingetArgs

#region Get-WingetUpgradeInfo
#-------------------------------------------------------------------------------
LogInfo '--- Get-WingetUpgradeInfo ---' -ForegroundColor Cyan

Reset-Mock -Upgrade Available
$i = Get-WingetUpgradeInfo -Id 'Vendor.App'
Assert-Check 'Upgrade info: Available with versions' ($i.State -eq 'Available' -and $i.Installed -eq '1.0.0' -and $i.Available -eq '2.0.0') ($i | Out-String)
Assert-Check 'Upgrade check is read-only: no install or upgrade run' ($script:WingetCalls.Count -eq 0 -and $script:CheckCalls.Count -eq 1 -and $script:CheckCalls[0] -match '^list .*--upgrade-available')

Reset-Mock -Upgrade UpToDate
$i = Get-WingetUpgradeInfo -Id 'Vendor.App'
Assert-Check 'Upgrade info: UpToDate' ($i.State -eq 'UpToDate' -and -not $i.Available)

Reset-Mock -Upgrade Unknown
$i = Get-WingetUpgradeInfo -Id 'Vendor.App'
Assert-Check 'Upgrade info: unexpected output is Unknown' ($i.State -eq 'Unknown')
#endregion Get-WingetUpgradeInfo

#region Install-Packages
#-------------------------------------------------------------------------------
LogInfo '--- Install-Packages ---' -ForegroundColor Cyan

# Regression: the shape used by 0-install-pre-requisites.ps1 (capitalised keys, no installerType).
Reset-Mock
$r = @(Install-Packages -packages @(@{ Id = 'Vendor.One'; Scope = 'user' }) -Unattended -PassThru)
$c = @(Get-WingetCall)
Assert-Check 'Id/Scope only (no installerType) installs without a validation error' ($r.Count -eq 1 -and $r[0].Action -eq 'Installed' -and $r[0].Success)
Assert-Check 'No --installer-type passed to winget' ($c.Count -eq 1 -and $c[0] -notmatch '--installer-type' -and $c[0] -match '--scope user')

Reset-Mock
$r = @(Install-Packages -packages @(@{ Id = 'Vendor.Two' }) -Unattended -PassThru)
$c = @(Get-WingetCall)
Assert-Check 'No scope and no installerType installs' ($r.Count -eq 1 -and $r[0].Action -eq 'Installed')
Assert-Check 'No --scope passed to winget' ($c.Count -eq 1 -and $c[0] -notmatch '--scope')

Reset-Mock
$r = @(Install-Packages -packages @([PSCustomObject]@{ id = 'Vendor.Obj'; scope = 'user' }) -Unattended -PassThru)
Assert-Check 'PSCustomObject package entries work' ($r.Count -eq 1 -and $r[0].Action -eq 'Installed')

Reset-Mock
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Three'; scope = 'user'; installerType = 'msi' }) -Unattended -PassThru)
$c = @(Get-WingetCall)
Assert-Check 'installerType is passed to winget' ($r[0].Action -eq 'Installed' -and $c[0] -match '--installer-type msi')

Show-Expected 'ERROR for Vendor.BadType and Vendor.BadScope: invalid values are rejected, the list continues.'
Reset-Mock
$r = @(Install-Packages -packages @(
        @{ id = 'Vendor.BadType'; installerType = 'zip' }
        @{ id = 'Vendor.BadScope'; scope = 'galaxy' }
        @{ id = 'Vendor.Good'; scope = 'user' }
    ) -Unattended -PassThru 2>$null)
$c = @(Get-WingetCall)
Assert-Check 'Invalid installerType/scope fail only their own package' (
    $r.Count -eq 3 -and $r[0].Action -eq 'Failed' -and $r[1].Action -eq 'Failed' -and $r[2].Action -eq 'Installed')
Assert-Check 'winget is not run for invalid entries' ($c.Count -eq 1 -and $c[0] -match 'Vendor\.Good')

Reset-Mock -Installed 'Vendor.Have'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -PassThru)
Assert-Check 'Installed + Unattended: skipped, nothing run' ($r[0].Action -eq 'Skipped' -and $r[0].Success -and @(Get-WingetCall).Count -eq 0)
Assert-Check 'Installed + Unattended skip: no update check made' ($script:CheckCalls.Count -eq 0)

Reset-Mock -Installed 'Vendor.Have'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -IfInstalled Update -PassThru)
$c = @(Get-WingetCall)
Assert-Check 'Installed + -IfInstalled Update (check unclear): upgrade runs' ($r[0].Action -eq 'Updated' -and $c.Count -eq 1 -and $c[0] -match '^upgrade ')

Reset-Mock -Installed 'Vendor.Have' -Upgrade Available
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -IfInstalled Update -PassThru)
Assert-Check 'Update available + Unattended Update: upgrade runs' ($r[0].Action -eq 'Updated' -and @(Get-WingetCall).Count -eq 1 -and $script:CheckCalls.Count -eq 1)

Reset-Mock -Installed 'Vendor.Have' -Upgrade UpToDate
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -IfInstalled Update -PassThru)
Assert-Check 'Up to date + Unattended Update: NoChange, no upgrade run' ($r[0].Action -eq 'NoChange' -and $r[0].Success -and @(Get-WingetCall).Count -eq 0)

Reset-Mock -Installed 'Vendor.Have' -Upgrade UpToDate
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -IfInstalled Update -NoUpdateCheck -PassThru)
Assert-Check '-NoUpdateCheck: no check made, upgrade runs' ($r[0].Action -eq 'Updated' -and $script:CheckCalls.Count -eq 0 -and @(Get-WingetCall).Count -eq 1)

Reset-Mock -Installed 'Vendor.Have' -Upgrade UpToDate
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -PassThru)
Assert-Check 'Interactive, up to date: no question asked, NoChange' ($r[0].Action -eq 'NoChange' -and $script:LastPrompt -eq '' -and @(Get-WingetCall).Count -eq 0)

Reset-Mock -Installed 'Vendor.Have' -Upgrade Available -Answers 'U'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -PassThru)
Assert-Check 'Interactive, update available: prompt shows versions' ($script:LastPrompt -match [regex]::Escape('1.0.0 -> 2.0.0')) $script:LastPrompt
Assert-Check 'Interactive, update available: answering U upgrades' ($r[0].Action -eq 'Updated' -and @(Get-WingetCall).Count -eq 1)

Reset-Mock -Installed 'Vendor.Have' -Upgrade Available -Answers 'S'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -PassThru)
Assert-Check 'Interactive, update available: answering S skips' ($r[0].Action -eq 'Skipped' -and @(Get-WingetCall).Count -eq 0)

$extPath = $PSCommandPath   # any path that exists

Reset-Mock
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Ext'; detectPath = $extPath }) -PassThru)
Assert-Check 'DetectPath exists, not listed by winget: External, no prompt, nothing run' ($r[0].Action -eq 'External' -and $r[0].Success -and $script:LastPrompt -eq '' -and @(Get-WingetCall).Count -eq 0)

Reset-Mock
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Ext'; detectPath = (Join-Path $env:TEMP "missing-$([guid]::NewGuid().ToString('N'))") }) -Unattended -PassThru)
Assert-Check 'DetectPath missing: normal install' ($r[0].Action -eq 'Installed' -and @(Get-WingetCall).Count -eq 1)

Reset-Mock -Installed 'Vendor.Ext'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Ext'; detectPath = $extPath }) -Unattended -PassThru)
Assert-Check 'Listed by winget: DetectPath is ignored, normal handling' ($r[0].Action -eq 'Skipped')

Reset-Mock -Installed 'Vendor.Have' -ExitCode (-1978335189)
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Have' }) -Unattended -IfInstalled Update -PassThru)
Assert-Check 'No-update-available exit code from upgrade is NoChange, success' ($r[0].Action -eq 'NoChange' -and $r[0].Success)

# Installer type changed: winget cannot upgrade in place (exit code -1978335090)
$techCode = -1978335090

Show-Expected 'WARNING: installer type changed; answer R reinstalls.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode -Answers 'U', 'R'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech'; scope = 'user' }) -PassThru 2>$null)
$calls = @($script:WingetCalls)
Assert-Check 'Installer type changed + R: upgrade, uninstall, install in order' (
    $r[0].Action -eq 'Reinstalled' -and $r[0].Success -and $calls.Count -eq 3 -and
    $calls[0] -match '^upgrade ' -and $calls[1] -match '^uninstall .*Vendor\.Tech' -and $calls[2] -match '^install .*--scope user') ($calls -join ' | ')

Show-Expected 'WARNING: installer type changed; answer S skips.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode -Answers 'U', 'S'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech' }) -PassThru 2>$null)
Assert-Check 'Installer type changed + S: Skipped, nothing uninstalled' ($r[0].Action -eq 'Skipped' -and $r[0].Success -and $script:WingetCalls.Count -eq 1)

Show-Expected 'WARNING and ERROR: installer type changed; unattended without -AllowReinstall fails.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech' }) -Unattended -IfInstalled Update -PassThru 2>$null)
Assert-Check 'Installer type changed, unattended: Failed, no prompt, nothing uninstalled' (
    $r[0].Action -eq 'Failed' -and -not $r[0].Success -and $script:WingetCalls.Count -eq 1 -and $script:LastPrompt -eq '')

Show-Expected 'WARNING: installer type changed; -AllowReinstall reinstalls.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech' }) -Unattended -IfInstalled Update -AllowReinstall -PassThru 2>$null)
Assert-Check 'Installer type changed, unattended -AllowReinstall: Reinstalled without a prompt' (
    $r[0].Action -eq 'Reinstalled' -and $r[0].Success -and $script:WingetCalls.Count -eq 3 -and $script:LastPrompt -eq '')

Show-Expected 'WARNING and ERROR: the uninstall fails, so no install is attempted.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode -UninstallExit 1603
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech' }) -Unattended -IfInstalled Update -AllowReinstall -PassThru 2>$null)
Assert-Check 'Uninstall fails: Failed, install not attempted' (
    $r[0].Action -eq 'Failed' -and $r[0].ExitCode -eq 1603 -and $script:WingetCalls.Count -eq 2 -and @($script:WingetCalls | Where-Object { $_ -match '^install ' }).Count -eq 0)

Show-Expected 'WARNING and ERROR: the install fails after the uninstall.'
Reset-Mock -Installed 'Vendor.Tech' -Upgrade Available -UpgradeExit $techCode -ExitCode 1603
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Tech' }) -Unattended -IfInstalled Update -AllowReinstall -PassThru 2>$null)
Assert-Check 'Install fails after uninstall: Failed with the install exit code' (
    $r[0].Action -eq 'Failed' -and $r[0].ExitCode -eq 1603 -and $script:WingetCalls.Count -eq 3)

if ($PSVersionTable.PSEdition -eq 'Core') {
    Show-Expected 'WARNING and ERROR: the PowerShell 7 host guard refuses to reinstall Microsoft.PowerShell.'
    Reset-Mock -Installed 'Microsoft.PowerShell' -Upgrade Available -UpgradeExit $techCode
    $r = @(Install-Packages -packages @(@{ id = 'Microsoft.PowerShell' }) -Unattended -IfInstalled Update -AllowReinstall -PassThru 2>$null)
    Assert-Check 'Microsoft.PowerShell is not reinstalled from PowerShell 7' ($r[0].Action -eq 'Failed' -and $script:WingetCalls.Count -eq 1)
}

Show-Expected 'ERROR: winget exit code 1603 is reported as Failed.'
Reset-Mock -ExitCode 1603
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Fail' }) -Unattended -PassThru 2>$null)
Assert-Check 'Non-zero winget exit code is Failed' ($r[0].Action -eq 'Failed' -and -not $r[0].Success -and $r[0].ExitCode -eq 1603)

Show-Expected 'A "What if:" line is expected: -WhatIf shows what would run and installs nothing.'
Reset-Mock
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Plan' }) -Unattended -WhatIf -PassThru)
Assert-Check '-WhatIf runs nothing' ($r[0].Action -eq 'WhatIf' -and $r[0].Success -and @(Get-WingetCall).Count -eq 0)

Show-Expected 'ERROR: an entry without an id is ignored.'
Reset-Mock
$r = @(Install-Packages -packages @(@{ scope = 'user' }, @{ id = 'Vendor.After' }) -Unattended -PassThru 2>$null)
Assert-Check 'Entry without id is ignored, later entries still run' ($r.Count -eq 1 -and $r[0].Id -eq 'Vendor.After')

Show-Expected 'WARNING: Aborting installation (answer A).'
Reset-Mock -Answers 'I', 'A', 'I'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.A' }, @{ id = 'Vendor.B' }, @{ id = 'Vendor.C' }) -PassThru 2>$null)
Assert-Check 'Interactive Abort stops the list (no exit)' ($r.Count -eq 2 -and $r[0].Action -eq 'Installed' -and $r[1].Action -eq 'Aborted')

Reset-Mock -Answers 'S'
$r = @(Install-Packages -packages @(@{ id = 'Vendor.Skip' }) -PassThru)
Assert-Check 'Interactive Skip' ($r[0].Action -eq 'Skipped' -and @(Get-WingetCall).Count -eq 0)
#endregion Install-Packages

#region Real script package lists
#-------------------------------------------------------------------------------
LogInfo '--- Install script package lists ---' -ForegroundColor Cyan

$installScript = Join-Path -Path $CsDev_Scripts -ChildPath '_Install\1-0c-install-pre-requisites.ps1'

if (Test-Path -LiteralPath $installScript -PathType Leaf) {
    $tokens = $null
    $errors = $null
    $ast    = [System.Management.Automation.Language.Parser]::ParseFile($installScript, [ref]$tokens, [ref]$errors)

    Assert-Check "$(Split-Path -Path $installScript -Leaf) parses without errors" ($errors.Count -eq 0)

    foreach ($listName in 'InitialPackages', 'packages') {
        $assign = $ast.Find({
                param($n)
                $n -is [System.Management.Automation.Language.AssignmentStatementAst] -and
                $n.Left.Extent.Text -eq "`$$listName"
            }, $true)

        if (-not $assign) {
            LogWarning "`$$listName not found in the install script: check skipped."
            continue
        }

        $entries = @($assign.Right.FindAll({ param($n) $n -is [System.Management.Automation.Language.HashtableAst] }, $true))
        $missing = @($entries | Where-Object {
                -not ($_.KeyValuePairs | Where-Object { $_.Item1.Extent.Text -ieq 'id' })
            }).Count

        Assert-Check "`$$listName has entries and each has an Id" ($entries.Count -gt 0 -and $missing -eq 0) "$missing without Id"
    }
}
else {
    LogWarning "Install script not found: $installScript. Check skipped."
}
#endregion Real script package lists

#-------------------------------------------------------------------------------
# Summary
#-------------------------------------------------------------------------------
Remove-Item -Path 'Function:\winget', 'Function:\Read-Host' -ErrorAction SilentlyContinue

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
