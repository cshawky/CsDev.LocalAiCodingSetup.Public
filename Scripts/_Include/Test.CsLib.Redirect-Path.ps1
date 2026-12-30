#Requires -Version 5.1
<#
.SYNOPSIS
    Automated tests for the Get-RedirectPath and Set-RedirectPath library functions.

.DESCRIPTION
    Creates throw-away files and folders under <TestRoot>\Source and <TestRoot>\Dest,
    runs every redirect scenario for a file (SymbolicLink) and a folder (Junction),
    checks the outcome with pass/fail assertions and prints a summary.

    Scenarios run for BOTH a file and a folder:

        T01  Neither source nor destination exists
        T02  Source missing, destination exists
        T03  Source exists, destination missing (source is moved)
        T04  Both exist, no backup switch (must fail, nothing changed)
        T05  Both exist, -BackupSource (backup the source, link to existing destination)
        T06  Both exist, -BackupDest (backup the destination, move source into place, link)
        T07  Both exist, -BackupSource and -BackupDest
        T08  Run twice (second run must change nothing)
        T09  Source is already a link to somewhere else (must fail, link untouched)
        T10  Dangling link (destination deleted) is detected and repaired
        T11  -WhatIf makes no changes
        T12  Wrong -LinkType for the item (must fail, nothing changed)
        T13  Paths containing spaces

    Scenarios that run once:

        C01-C04  Get-RedirectPath on missing path, file, folder and hard link
        C05-C08  Same path, nested paths and UNC junction are rejected

    Symbolic links need an elevated prompt or Windows Developer Mode. When they are
    not available the file scenarios are skipped, not failed. Junctions never need
    elevation.

    Error lines such as "ERROR: Source and Destination both exist" are EXPECTED in the
    output of the scenarios that test failure handling. Only PASS/FAIL lines matter.

    The test root is deleted before and after the run (links are removed first so
    link targets are never followed). Use -KeepFiles to leave it for inspection.

.PARAMETER TestRoot
    Folder for the test data. Defaults to <CsDev_Base>\Test. The folder name must
    contain "Test" as a safety check, because the contents are deleted.

.PARAMETER KeepFiles
    Do not delete the test data when the run finishes.

.EXAMPLE
    .\Test.Redirect-Path.ps1
    .\Test.Redirect-Path.ps1 -KeepFiles
    .\Test.Redirect-Path.ps1 -TestRoot 'D:\Scratch\Test'

.NOTES
    Version:        1.1.1
    Author:         CShawky
    Created:        2026-10-11
    Last Modified:  2026-11-22
    Changes:        1.1.1 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.0 Rewritten with assertions, backup scenarios, robustness cases,
                          safe cleanup and no mandatory elevation. Logging comes from
                          CsLib.All-Modules.ps1 (no output redirection needed).
                    1.0.0 Initial version (printed results, no assertions)
#>

[CmdletBinding()]
param(
    [string]$TestRoot,
    [switch]$KeepFiles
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

if (-not (Get-Command -Name 'Set-RedirectPath' -ErrorAction SilentlyContinue)) {
    Write-Error "ERROR: Set-RedirectPath not found. Check CsLib.Redirect-Path.ps1 is listed in CsLib.All-Modules.ps1."
    exit 1
}

#region Configuration
#-------------------------------------------------------------------------------
if (-not $TestRoot) {
    $baseRoot = if ($CsDev_Base) { $CsDev_Base } else { 'C:\Dev' }
    $TestRoot = Join-Path -Path $baseRoot -ChildPath 'Test'
}

$TestRoot   = [IO.Path]::GetFullPath($TestRoot).TrimEnd('\')
$SourceRoot = Join-Path -Path $TestRoot -ChildPath 'Source'
$DestRoot   = Join-Path -Path $TestRoot -ChildPath 'Dest'

# The test root is deleted, so refuse anything that does not look like a test folder.
if ($TestRoot.Length -le 3 -or (Split-Path -Path $TestRoot -Leaf) -notmatch 'Test') {
    LogError "Unsafe TestRoot '$TestRoot'. The folder name must contain 'Test'."
    exit 1
}

$Kinds = @(
    @{ Name = 'File';   LinkType = 'SymbolicLink'; Ext = '.json' },
    @{ Name = 'Folder'; LinkType = 'Junction';     Ext = ''      }
)

$script:PassCount = 0
$script:FailCount = 0
$script:SkipCount = 0
$script:Failures  = [System.Collections.Generic.List[string]]::new()
#endregion Configuration

#region Test framework
#-------------------------------------------------------------------------------
function Write-TestLog {
    param(
        [string]$Message,

        [ValidateSet('Info', 'Header', 'Pass', 'Fail', 'Skip')]
        [string]$Kind = 'Info'
    )

    # LogInfo writes to the console and log file only, never to the output stream.
    switch ($Kind) {
        'Header' { LogInfo $Message -ForegroundColor Cyan }
        'Pass'   { LogInfo $Message -ForegroundColor Green }
        'Fail'   { LogInfo $Message -ForegroundColor Red }
        'Skip'   { LogInfo $Message -ForegroundColor DarkYellow }
        default  { LogInfo $Message }
    }
}

function Assert-Check {
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][bool]$Condition,
        [string]$Detail = ''
    )

    if ($Condition) {
        $script:PassCount++
        Write-TestLog "PASS  $Name" -Kind Pass
    }
    else {
        $script:FailCount++
        $script:Failures.Add($Name)

        $line = "FAIL  $Name"
        if ($Detail) { $line += "  ($Detail)" }
        Write-TestLog $line -Kind Fail
    }
}

function Add-Skip {
    param([string]$Name, [string]$Reason)

    $script:SkipCount++
    Write-TestLog "SKIP  $Name  ($Reason)" -Kind Skip
}

function Get-ResultDetail {
    param($Result)

    if ($null -eq $Result) { return 'no result returned' }
    "Action=$($Result.Action); Message=$($Result.Message)"
}
#endregion Test framework

#region Test helpers
#-------------------------------------------------------------------------------
function Remove-TestTree {
    # Links are deleted as links (never followed); everything else is deleted normally.
    param([Parameter(Mandatory)][string]$Path)

    if (-not (Test-Path -LiteralPath $Path)) { return }

    $reparse   = [IO.FileAttributes]::ReparsePoint
    $directory = [IO.FileAttributes]::Directory

    foreach ($child in Get-ChildItem -LiteralPath $Path -Force) {

        if (($child.Attributes -band $reparse) -eq $reparse) {
            if (($child.Attributes -band $directory) -eq $directory) {
                [IO.Directory]::Delete($child.FullName)
            }
            else {
                [IO.File]::Delete($child.FullName)
            }
        }
        else {
            Remove-Item -LiteralPath $child.FullName -Recurse -Force
        }
    }

    Remove-Item -LiteralPath $Path -Force
}

function Reset-TestEnvironment {
    # Source first: it holds the links.
    Remove-TestTree -Path $SourceRoot
    Remove-TestTree -Path $DestRoot

    [void][IO.Directory]::CreateDirectory($SourceRoot)
    [void][IO.Directory]::CreateDirectory($DestRoot)
}

function New-TestData {
    # Create a file, or a folder holding Dummy.txt, containing $Content.
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][ValidateSet('File', 'Folder')][string]$Kind,
        [Parameter(Mandatory)][string]$Content
    )

    if ($Kind -eq 'File') {
        [void][IO.Directory]::CreateDirectory((Split-Path -Path $Path -Parent))
        Set-Content -LiteralPath $Path -Value $Content
    }
    else {
        [void][IO.Directory]::CreateDirectory($Path)
        Set-Content -LiteralPath (Join-Path -Path $Path -ChildPath 'Dummy.txt') -Value $Content
    }
}

function Get-TestData {
    # Read what New-TestData wrote. $null = nothing there, '' = empty file.
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][ValidateSet('File', 'Folder')][string]$Kind
    )

    $file = if ($Kind -eq 'Folder') { Join-Path -Path $Path -ChildPath 'Dummy.txt' } else { $Path }

    if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { return $null }

    $text = Get-Content -LiteralPath $file -Raw
    if ($null -eq $text) { return '' }
    $text.Trim()
}

function New-CasePath {
    # Unique Source/Dest pair for one scenario, e.g. ...\Source\T01-NeitherExists-File.json
    param(
        [Parameter(Mandatory)][string]$Case,
        [Parameter(Mandatory)][hashtable]$Kind
    )

    $leaf = '{0}-{1}{2}' -f $Case, $Kind.Name, $Kind.Ext

    [PSCustomObject]@{
        Src = Join-Path -Path $SourceRoot -ChildPath $leaf
        Dst = Join-Path -Path $DestRoot   -ChildPath $leaf
    }
}

function Invoke-Set {
    # Call Set-RedirectPath and return only its result object.
    param([Parameter(Mandatory)][hashtable]$Params)

    $Params['Quiet'] = $true
    $output = @(Set-RedirectPath @Params -PassThru)

    $output |
        Where-Object { $_.PSObject.Properties['Action'] } |
        Select-Object -Last 1
}

function Test-SymlinkCapability {
    $target = Join-Path -Path $TestRoot -ChildPath 'probe-target.txt'
    $link   = Join-Path -Path $TestRoot -ChildPath 'probe-link.txt'
    $ok     = $false

    try {
        Set-Content -LiteralPath $target -Value 'probe'
        New-Item -ItemType SymbolicLink -Path $link -Target $target -ErrorAction Stop | Out-Null
        $ok = $true
    }
    catch {
        $ok = $false
    }
    finally {
        [IO.File]::Delete($link)
        [IO.File]::Delete($target)
    }

    $ok
}
#endregion Test helpers

#region Scenarios run for both a file and a folder
#-------------------------------------------------------------------------------
function Invoke-KindScenarios {
    param([Parameter(Mandatory)][hashtable]$K)

    $kind      = $K.Name
    $type      = $K.LinkType
    $tag       = "[$kind]"
    $wrongType = if ($type -eq 'Junction') { 'SymbolicLink' } else { 'Junction' }

    # T01 - neither exists ------------------------------------------------------
    $p = New-CasePath 'T01-NeitherExists' $K
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T01 $tag neither exists: destination created and linked" ($r.Success -and $r.Action -eq 'DestinationCreatedAndLinked') (Get-ResultDetail $r)
    Assert-Check "T01 $tag source is a $type pointing at the destination"  ($s.IsLink -and $s.IsCorrect -and $s.LinkType -eq $type)
    Assert-Check "T01 $tag destination exists"                              (Test-Path -LiteralPath $p.Dst)

    # T02 - source missing, destination exists ----------------------------------
    $p = New-CasePath 'T02-DestOnly' $K
    New-TestData $p.Dst $kind 'DEST'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T02 $tag source missing: link created"             ($r.Success -and $r.Action -eq 'LinkCreated') (Get-ResultDetail $r)
    Assert-Check "T02 $tag link points at the destination"            ($s.IsLink -and $s.IsCorrect)
    Assert-Check "T02 $tag destination data reachable through source" ((Get-TestData $p.Src $kind) -eq 'DEST')

    # T03 - source exists, destination missing ----------------------------------
    $p = New-CasePath 'T03-SourceOnly' $K
    New-TestData $p.Src $kind 'SRC'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    $d = Get-RedirectPath -Source $p.Dst
    Assert-Check "T03 $tag destination missing: source moved and linked" ($r.Success -and $r.Action -eq 'MovedAndLinked') (Get-ResultDetail $r)
    Assert-Check "T03 $tag source is now a link to the destination"      ($s.IsLink -and $s.IsCorrect)
    Assert-Check "T03 $tag destination is real data, not a link"         ($d.Exists -and -not $d.IsLink)
    Assert-Check "T03 $tag data preserved at destination"                ((Get-TestData $p.Dst $kind) -eq 'SRC')
    Assert-Check "T03 $tag data still reachable through source"          ((Get-TestData $p.Src $kind) -eq 'SRC')

    # T04 - both exist, no backup switch ----------------------------------------
    $p = New-CasePath 'T04-BothNoBackup' $K
    New-TestData $p.Src $kind 'SRC'
    New-TestData $p.Dst $kind 'DEST'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src
    Assert-Check "T04 $tag both exist, no switch: fails"       (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)
    Assert-Check "T04 $tag source left untouched"              (-not $s.IsLink -and (Get-TestData $p.Src $kind) -eq 'SRC')
    Assert-Check "T04 $tag destination left untouched"         ((Get-TestData $p.Dst $kind) -eq 'DEST')

    # T05 - both exist, -BackupSource -------------------------------------------
    $p = New-CasePath 'T05-BackupSource' $K
    New-TestData $p.Src $kind 'SRC'
    New-TestData $p.Dst $kind 'DEST'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type; BackupSource = $true }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T05 $tag -BackupSource succeeds"                      ($r.Success -and $r.Action -eq 'BackedUpSourceAndLinked') (Get-ResultDetail $r)
    Assert-Check "T05 $tag source is a link to the existing destination" ($s.IsLink -and $s.IsCorrect)
    Assert-Check "T05 $tag destination data unchanged"                  ((Get-TestData $p.Dst $kind) -eq 'DEST')
    Assert-Check "T05 $tag one backup reported, holding the old source" ($r.BackupPaths.Count -eq 1 -and (Get-TestData $r.BackupPaths[0] $kind) -eq 'SRC')

    # T06 - both exist, -BackupDest ---------------------------------------------
    $p = New-CasePath 'T06-BackupDest' $K
    New-TestData $p.Src $kind 'SRC'
    New-TestData $p.Dst $kind 'DEST'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type; BackupDest = $true }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T06 $tag -BackupDest succeeds"                       ($r.Success -and $r.Action -eq 'BackedUpDestAndLinked') (Get-ResultDetail $r)
    Assert-Check "T06 $tag source is a link to the destination"        ($s.IsLink -and $s.IsCorrect)
    Assert-Check "T06 $tag source data moved into the destination"     ((Get-TestData $p.Dst $kind) -eq 'SRC')
    Assert-Check "T06 $tag one backup reported, holding the old dest"  ($r.BackupPaths.Count -eq 1 -and (Get-TestData $r.BackupPaths[0] $kind) -eq 'DEST')

    # T07 - both exist, both backup switches ------------------------------------
    $p = New-CasePath 'T07-BackupBoth' $K
    New-TestData $p.Src $kind 'SRC'
    New-TestData $p.Dst $kind 'DEST'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type; BackupSource = $true; BackupDest = $true }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T07 $tag both switches succeed"                  ($r.Success -and $r.Action -eq 'BackedUpBothAndLinked') (Get-ResultDetail $r)
    Assert-Check "T07 $tag source is a link to a fresh destination" ($s.IsLink -and $s.IsCorrect -and [string]::IsNullOrEmpty((Get-TestData $p.Dst $kind)))
    Assert-Check "T07 $tag two backups hold the old source and dest" ($r.BackupPaths.Count -eq 2 -and (Get-TestData $r.BackupPaths[0] $kind) -eq 'SRC' -and (Get-TestData $r.BackupPaths[1] $kind) -eq 'DEST')

    # T08 - idempotent ----------------------------------------------------------
    $p = New-CasePath 'T08-Idempotent' $K
    New-TestData $p.Dst $kind 'DEST'
    $null = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    Assert-Check "T08 $tag second run changes nothing" ($r.Success -and $r.Action -eq 'NoChange') (Get-ResultDetail $r)
    Assert-Check "T08 $tag data intact after second run" ((Get-TestData $p.Src $kind) -eq 'DEST')

    # T09 - existing link points somewhere else ---------------------------------
    $p = New-CasePath 'T09-WrongLink' $K
    $o = New-CasePath 'T09-OtherTarget' $K
    New-TestData $o.Dst $kind 'OTHER'
    New-TestData $p.Dst $kind 'DEST'
    New-Item -ItemType $type -Path $p.Src -Target $o.Dst | Out-Null
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src -Destination $o.Dst
    Assert-Check "T09 $tag link to another place: fails"        (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)
    Assert-Check "T09 $tag original link left untouched"        ($s.IsLink -and $s.IsCorrect)

    # T10 - dangling link is detected and repaired ------------------------------
    $p = New-CasePath 'T10-Dangling' $K
    $null = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    Remove-Item -LiteralPath $p.Dst -Recurse -Force
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T10 $tag dangling link still reported as existing" ($s.Exists -and $s.IsLink -and -not $s.TargetExists)
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    Assert-Check "T10 $tag missing destination recreated"           ($r.Success -and $r.Action -eq 'DestinationRepaired') (Get-ResultDetail $r)
    Assert-Check "T10 $tag destination exists again"                (Test-Path -LiteralPath $p.Dst)

    # T11 - -WhatIf makes no changes --------------------------------------------
    $p = New-CasePath 'T11-WhatIf' $K
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type; WhatIf = $true }
    Assert-Check "T11 $tag -WhatIf reports a valid plan"  ($r.Success -and $r.WhatIf) (Get-ResultDetail $r)
    Assert-Check "T11 $tag -WhatIf created nothing"       (-not (Test-Path -LiteralPath $p.Src) -and -not (Test-Path -LiteralPath $p.Dst))

    # T12 - wrong link type for the item ----------------------------------------
    $p = New-CasePath 'T12-WrongType' $K
    New-TestData $p.Src $kind 'SRC'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $wrongType }
    $s = Get-RedirectPath -Source $p.Src
    Assert-Check "T12 $tag -LinkType $wrongType on a $($kind.ToLower()): fails" (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)
    Assert-Check "T12 $tag source and destination untouched"                    (-not $s.IsLink -and (Get-TestData $p.Src $kind) -eq 'SRC' -and -not (Test-Path -LiteralPath $p.Dst))

    # T13 - spaces in the path --------------------------------------------------
    $p = New-CasePath 'T13 Spaces In Name' $K
    New-TestData $p.Src $kind 'SRC'
    $r = Invoke-Set @{ Source = $p.Src; Destination = $p.Dst; LinkType = $type }
    $s = Get-RedirectPath -Source $p.Src -Destination $p.Dst
    Assert-Check "T13 $tag path with spaces: moved and linked" ($r.Success -and $r.Action -eq 'MovedAndLinked' -and $s.IsCorrect) (Get-ResultDetail $r)
    Assert-Check "T13 $tag data preserved"                     ((Get-TestData $p.Dst $kind) -eq 'SRC')
}
#endregion Scenarios run for both a file and a folder

#region Scenarios run once
#-------------------------------------------------------------------------------
function Invoke-CommonScenarios {

    # C01 - Get-RedirectPath on a missing path ----------------------------------
    $missing = Join-Path -Path $SourceRoot -ChildPath 'C01-Missing'
    $s = Get-RedirectPath -Source $missing
    Assert-Check 'C01 missing path reported as Missing' (-not $s.Exists -and $s.Kind -eq 'Missing' -and -not $s.IsLink)

    # C02 - plain file ----------------------------------------------------------
    $plainFile = Join-Path -Path $SourceRoot -ChildPath 'C02-Plain.txt'
    New-TestData $plainFile 'File' 'plain'
    $s = Get-RedirectPath -Source $plainFile
    Assert-Check 'C02 plain file reported as File, not a link' ($s.Exists -and $s.Kind -eq 'File' -and -not $s.IsLink)

    # C03 - plain folder --------------------------------------------------------
    $plainFolder = Join-Path -Path $SourceRoot -ChildPath 'C03-Plain'
    New-TestData $plainFolder 'Folder' 'plain'
    $s = Get-RedirectPath -Source $plainFolder
    Assert-Check 'C03 plain folder reported as Folder, not a link' ($s.Exists -and $s.Kind -eq 'Folder' -and -not $s.IsLink)

    # C04 - a hard link is an ordinary file, not a redirect ---------------------
    $hardLink = Join-Path -Path $SourceRoot -ChildPath 'C04-HardLink.txt'
    try {
        New-Item -ItemType HardLink -Path $hardLink -Target $plainFile -ErrorAction Stop | Out-Null
        $s = Get-RedirectPath -Source $hardLink
        Assert-Check 'C04 hard link is not reported as a redirect' ($s.Exists -and -not $s.IsLink)
    }
    catch {
        Add-Skip 'C04 hard link is not reported as a redirect' 'hard links not available on this volume'
    }

    # C05-C07 - impossible path combinations are rejected -----------------------
    $nested = Join-Path -Path $SourceRoot -ChildPath 'C05-Nested'
    $child  = Join-Path -Path $nested -ChildPath 'child'
    New-TestData $nested 'Folder' 'SRC'

    $r = Invoke-Set @{ Source = $nested; Destination = $nested; LinkType = 'Junction' }
    Assert-Check 'C05 source equal to destination is rejected' (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)

    $r = Invoke-Set @{ Source = $nested; Destination = $child; LinkType = 'Junction' }
    Assert-Check 'C06 destination inside source is rejected' (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)

    $r = Invoke-Set @{ Source = $child; Destination = $nested; LinkType = 'Junction' }
    Assert-Check 'C07 source inside destination is rejected' (($r.Success -eq $false) -and $r.Action -eq 'Failed') (Get-ResultDetail $r)

    Assert-Check 'C05-C07 rejected requests changed nothing' ((Get-TestData $nested 'Folder') -eq 'SRC' -and -not (Test-Path -LiteralPath $child))

    # C08 - a junction cannot target a network path -----------------------------
    $uncSource = Join-Path -Path $SourceRoot -ChildPath 'C08-Unc'
    $r = Invoke-Set @{ Source = $uncSource; Destination = '\\invalid-server-name\share\data'; LinkType = 'Junction' }
    Assert-Check 'C08 junction to a UNC path is rejected' (($r.Success -eq $false) -and $r.Action -eq 'Failed' -and -not (Test-Path -LiteralPath $uncSource)) (Get-ResultDetail $r)
}
#endregion Scenarios run once

#region Main
#-------------------------------------------------------------------------------
Write-TestLog "=== Redirect-Path tests ===" -Kind Header
Write-TestLog "Test root: $TestRoot"

Reset-TestEnvironment
$canSymlink = Test-SymlinkCapability

foreach ($kindSpec in $Kinds) {

    if ($kindSpec.LinkType -eq 'SymbolicLink' -and -not $canSymlink) {
        Add-Skip "$($kindSpec.Name) scenarios T01-T13" 'symbolic links need an elevated prompt or Windows Developer Mode'
        continue
    }

    Write-TestLog "--- $($kindSpec.Name) redirects ($($kindSpec.LinkType)) ---" -Kind Header
    Invoke-KindScenarios -K $kindSpec
}

Write-TestLog '--- General checks ---' -Kind Header
Invoke-CommonScenarios

if (-not $KeepFiles) {
    Remove-TestTree -Path $SourceRoot
    Remove-TestTree -Path $DestRoot
}
else {
    Write-TestLog "Test data kept in $TestRoot"
}

Write-TestLog '=== Summary ===' -Kind Header
Write-TestLog ('Passed: {0}   Failed: {1}   Skipped: {2}' -f $script:PassCount, $script:FailCount, $script:SkipCount)

foreach ($failure in $script:Failures) {
    Write-TestLog "  FAILED: $failure" -Kind Fail
}

if ($script:FailCount -gt 0) {
    LogError "$($MyInvocation.MyCommand.Name) finished with $($script:FailCount) failure(s)"
    exit 1
}

LogInfo "$($MyInvocation.MyCommand.Name) finished: all checks passed" -ForegroundColor Green
exit 0
#endregion Main

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
