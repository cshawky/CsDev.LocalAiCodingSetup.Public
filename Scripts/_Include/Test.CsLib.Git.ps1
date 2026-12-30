#Requires -Version 5.1
<#
.SYNOPSIS
    Isolated functional tests for CsLib.Git.ps1.
.DESCRIPTION
    Loads the standard master include. Uses unique scratch repositories under
    <CsDev_Base>\Temp\Test-CsLib-Git, including a local bare remote.
    No network, OpenCode checkout, global Git configuration or user settings changed.
    Tests all eight public Git functions, output-stream contracts, validation,
    local fetch, tracked restoration, detached checkout and stale-lock refusal.
    Expected negative-test exceptions are caught; no Git process is killed.
    PASS lines honour -Quiet. FAIL lines and summary always display.
    Exit code 0 = all passed; 1 = failure or prerequisite/setup/cleanup error.
.PARAMETER Quiet
    Suppress routine PASS lines and Git command logging on the console.
.PARAMETER KeepScratch
    Retain only this run's unique scratch folder for diagnosis.
.NOTES
    Version: 1.0.2
    Author: CShawky
    Last Modified: 2026-11-25
    Requires Windows PowerShell 5.1+, Git and master include with CsLib.Git.ps1.
    Interactive Read-Host is stubbed in a child scope for prompt-path tests.
#>
[CmdletBinding()]
param([switch]$Quiet, [switch]$KeepScratch)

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

#region Test framework
$script:PassCount = 0
$script:FailCount = 0
$script:Failures = New-Object 'System.Collections.Generic.List[string]'
function Assert-Check {
    param([Parameter(Mandatory=$true)][string]$Name,
          [Parameter(Mandatory=$true)][bool]$Condition, [string]$Detail='')
    if ($Condition) {
        $script:PassCount++
        LogInfo "PASS  $Name" -ForegroundColor Green -Quiet:$Quiet
    }
    else {
        $script:FailCount++
        $script:Failures.Add($Name)
        if ($Detail) { $Name += "  ($Detail)" }
        LogError "FAIL  $Name"
    }
}
function Test-Case {
    param([string]$Name, [scriptblock]$Body)
    try {
        & $Body
        Assert-Check $Name $true
    }
    catch {
        Assert-Check $Name $false $_.Exception.Message
        LogException $Name -ErrorRecord $_
    }
}
function Require-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}
function Expect-Throw {
    param([scriptblock]$Body, [string]$Pattern='')
    $caught = $null
    try { & $Body | Out-Null } catch { $caught = $_ }
    if (-not $caught) { throw 'Expected exception was not raised.' }
    if ($Pattern -and $caught.Exception.Message -notmatch $Pattern) {
        throw "Unexpected exception: $($caught.Exception.Message)"
    }
}
# Fixture setup uses Git directly, not the library under test.
function Invoke-FixtureGit {
    param([string]$Path, [string[]]$Arguments)
    if ([string]::IsNullOrWhiteSpace($Path) -or
        -not (Test-Path -LiteralPath $Path -PathType Container)) {
        throw "Invalid fixture working directory: '$Path'"
    }
    $oldPreference = $ErrorActionPreference
    try {
        $ErrorActionPreference = 'Continue'
        $output = @(& git -C $Path @Arguments 2>&1)
        $code = $LASTEXITCODE
    }
    finally { $ErrorActionPreference = $oldPreference }
    if ($code -ne 0) { throw "Fixture Git failed ($code): $($Arguments -join ' '): $output" }
    return (($output -join "`n").Trim())
}
#endregion

$token = [guid]::NewGuid().ToString('N')
$testDir = Join-Path $CsDev_Base ('Temp\Test-CsLib-Git\' + $token)
$originalLocation = Get-Location
# Prevent inherited Git environment from redirecting fixture commands to a real repo.
$savedGitEnvironment = @{}
$gitEnvNames = @('GIT_DIR','GIT_WORK_TREE','GIT_INDEX_FILE','GIT_COMMON_DIR',
    'GIT_OBJECT_DIRECTORY','GIT_ALTERNATE_OBJECT_DIRECTORIES','GIT_NAMESPACE',
    'GIT_CONFIG','GIT_CONFIG_COUNT','GIT_CONFIG_PARAMETERS','GIT_CONFIG_GLOBAL','GIT_CONFIG_SYSTEM',
    'GIT_CONFIG_NOSYSTEM','GIT_AUTHOR_NAME','GIT_AUTHOR_EMAIL','GIT_AUTHOR_DATE',
    'GIT_COMMITTER_NAME','GIT_COMMITTER_EMAIL','GIT_COMMITTER_DATE')
foreach ($name in $gitEnvNames) {
    $savedGitEnvironment[$name] = [Environment]::GetEnvironmentVariable($name,'Process')
}
LogInfo '=== Test-CsLib-Git ===' -ForegroundColor Cyan
LogInfo "Scratch: $testDir" -Quiet:$Quiet
try {
    LogInfo '--- Prerequisites ---' -ForegroundColor Cyan
    if (-not (Get-Command git -CommandType Application -ErrorAction SilentlyContinue)) {
        throw 'Git executable not found.'
    }
    foreach ($name in @('Invoke-CsGit','Assert-CsGitRepositoryRoot','Update-CsGitTags',
        'Get-CsGitStableTags','Get-CsGitTagCommit','Select-CsGitStableTag',
        'Restore-CsGitTrackedFiles','Set-CsGitDetachedCommit')) {
        $loaded = [bool](Get-Command $name -CommandType Function -ErrorAction SilentlyContinue)
        Assert-Check "Function loaded: $name" $loaded
        if (-not $loaded) { throw "Missing required function: $name" }
    }
    foreach ($name in $gitEnvNames) {
        # Remove the variable, rather than assigning null/empty through .NET.
        Remove-Item -LiteralPath ('Env:' + $name) -ErrorAction SilentlyContinue
    }
    foreach ($name in $gitEnvNames) {
        if (Test-Path -LiteralPath ('Env:' + $name)) {
            throw "Unable to remove inherited Git environment variable: $name"
        }
    }
    [void][IO.Directory]::CreateDirectory($testDir)
    $emptyConfig = Join-Path $testDir 'empty.gitconfig'
    [IO.File]::WriteAllText($emptyConfig,'')
    $env:GIT_CONFIG_GLOBAL = $emptyConfig
    $env:GIT_CONFIG_SYSTEM = $emptyConfig
    $env:GIT_CONFIG_NOSYSTEM = '1'
    $env:GIT_AUTHOR_NAME = 'CsLib Git Test'
    $env:GIT_AUTHOR_EMAIL = 'cslib-test@example.invalid'
    $env:GIT_COMMITTER_NAME = $env:GIT_AUTHOR_NAME
    $env:GIT_COMMITTER_EMAIL = $env:GIT_AUTHOR_EMAIL
    $source = Join-Path $testDir 'source repo with spaces'
    $remote = Join-Path $testDir 'remote.git'
    $client = Join-Path $testDir 'client repo with spaces'
    foreach ($path in @($source,$remote,$client)) { [void][IO.Directory]::CreateDirectory($path) }
    LogInfo '--- Isolated fixtures ---' -ForegroundColor Cyan
    Invoke-FixtureGit $source @('init') | Out-Null
    Invoke-FixtureGit $source @('config','commit.gpgsign','false') | Out-Null
    $tracked = Join-Path $source 'tracked.txt'
    $firstCommit = $null
    $lastCommit = $null
    # Distinct commit dates make creator-date order deterministic without sleeps.
    for ($i=0; $i -lt 7; $i++) {
        $date = '2020-01-{0:D2}T12:00:00+00:00' -f ($i+1)
        $env:GIT_AUTHOR_DATE = $date
        $env:GIT_COMMITTER_DATE = $date
        [IO.File]::WriteAllText($tracked, "revision $i")
        Invoke-FixtureGit $source @('add','tracked.txt') | Out-Null
        Invoke-FixtureGit $source @('commit','-m',"fixture-$i") | Out-Null
        $lastCommit = Invoke-FixtureGit $source @('rev-parse','HEAD')
        if ($i -eq 0) { $firstCommit = $lastCommit }
        Invoke-FixtureGit $source @('tag',"v2.0.$i") | Out-Null
    }
    Invoke-FixtureGit $source @('tag','v1.99.0') | Out-Null
    Invoke-FixtureGit $source @('tag','v2.99.0-beta.1') | Out-Null
    Invoke-FixtureGit $source @('tag','v2.99.0-dev') | Out-Null
    Invoke-FixtureGit $source @('tag','-a','v2.1.0','-m','annotated fixture') | Out-Null
    Invoke-FixtureGit $remote @('init','--bare') | Out-Null
    Invoke-FixtureGit $source @('remote','add','origin',$remote) | Out-Null
    Invoke-FixtureGit $source @('push','origin','HEAD:refs/heads/main','--tags') | Out-Null
    Invoke-FixtureGit $client @('init') | Out-Null
    Invoke-FixtureGit $client @('remote','add','origin',$remote) | Out-Null

    LogInfo '--- Command execution and validation ---' -ForegroundColor Cyan
    Test-Case 'Invoke-CsGit returns exactly one stdout string, with no logging leakage' {
        $value = @(Invoke-CsGit $source @('rev-parse','HEAD') -Quiet)
        Require-True ($value.Count -eq 1 -and $value[0] -ceq $lastCommit) 'Unexpected stdout contract.'
    }
    Test-Case 'Invoke-CsGit -ShowOutput returns no success-stream objects' {
        $value = @(Invoke-CsGit $source @('status','--short') -ShowOutput -Quiet)
        Require-True ($value.Count -eq 0) 'Logging or command output leaked.'
    }
    Test-Case 'Quiet suppresses information-stream console logging' {
        $value = @(Invoke-CsGit $source @('rev-parse','HEAD') -Quiet 6>&1)
        Require-True ($value.Count -eq 1 -and $value[0] -ceq $lastCommit) 'Console information leaked.'
    }
    Test-Case 'Quiet commands still write to the log file' {
        $log = Get-Content -LiteralPath $logfile -Raw
        Require-True ($log.Contains($source) -and $log.Contains('rev-parse HEAD')) 'Expected Git log entry missing.'
    }
    Test-Case 'Nonzero native exit raises an exception' {
        Expect-Throw { Invoke-CsGit $source @('rev-parse','--verify','refs/heads/no-such-branch') -Quiet } 'Git exited with code'
    }
    Test-Case 'Missing directory is rejected' {
        Expect-Throw { Invoke-CsGit (Join-Path $testDir 'missing') @('status') -Quiet }
    }
    Test-Case 'Non-repository directory is rejected' {
        Expect-Throw { Assert-CsGitRepositoryRoot $testDir -Quiet }
    }
    Test-Case 'Repository root passes and emits no output' {
        $value = @(Assert-CsGitRepositoryRoot $source -Quiet)
        Require-True ($value.Count -eq 0) 'Root assertion emitted output.'
    }
    Test-Case 'Repository subdirectory is rejected as a root' {
        $sub = Join-Path $source 'subfolder'
        [void][IO.Directory]::CreateDirectory($sub)
        Expect-Throw { Assert-CsGitRepositoryRoot $sub -Quiet } 'Expected repository root'
    }
    Test-Case 'Git helper preserves caller location and ErrorActionPreference' {
        $before = (Get-Location).Path
        $preference = $ErrorActionPreference
        Expect-Throw { Invoke-CsGit $source @('not-a-real-git-command') -Quiet }
        Require-True ((Get-Location).Path -eq $before -and $ErrorActionPreference -eq $preference) 'Caller state changed.'
    }

    LogInfo '--- Fetch, tags and selection ---' -ForegroundColor Cyan
    Test-Case 'Fetch tags from local bare remote without success-stream leakage' {
        $value = @(Update-CsGitTags $client -Quiet)
        Require-True ($value.Count -eq 0) 'Fetch leaked output.'
        $sha = Get-CsGitTagCommit $client 'v2.0.0' -Quiet
        Require-True ($sha -ceq $firstCommit) 'Fetched tag missing or incorrect.'
    }
    Test-Case 'Invalid remote option is rejected' {
        Expect-Throw { Update-CsGitTags $client -Remote '--invalid' -Quiet } 'Remote cannot start'
    }
    Test-Case 'Stable tags exclude V1 and prerelease suffixes' {
        $tags = @(Get-CsGitStableTags $client -MajorVersion 2 -Quiet)
        Require-True ($tags.Count -eq 8) "Expected 8 stable V2 tags, got $($tags.Count)."
        Require-True (@($tags | Where-Object { $_ -notmatch '^v2\.\d+\.\d+$' }).Count -eq 0) 'Unexpected tag included.'
    }
    Test-Case 'Count limit returns five tags in descending creator-date order' {
        $tags = @(Get-CsGitStableTags $client -Count 5 -Quiet)
        Require-True ($tags.Count -eq 5) 'Count limit failed.'
        # v2.0.6 and annotated v2.1.0 share a date, so do not assume their tie order.
        Require-True ($tags[0] -in @('v2.0.6','v2.1.0') -and $tags[2] -eq 'v2.0.5') 'Unexpected date ordering.'
    }
    Test-Case 'MajorVersion is reusable for V1; absent major returns empty' {
        $one = @(Get-CsGitStableTags $client -MajorVersion 1 -Quiet)
        $none = @(Get-CsGitStableTags $client -MajorVersion 9 -Quiet)
        Require-True ($one.Count -eq 1 -and $one[0] -eq 'v1.99.0' -and $none.Count -eq 0) 'Major filtering failed.'
    }
    Test-Case 'Lightweight and annotated tags resolve to peeled commits' {
        Require-True ((Get-CsGitTagCommit $client 'v2.0.0' -Quiet) -eq $firstCommit) 'Lightweight resolution failed.'
        Require-True ((Get-CsGitTagCommit $client 'v2.1.0' -Quiet) -eq $lastCommit) 'Annotated resolution failed.'
    }
    Test-Case 'Missing and invalid tag names are rejected' {
        Expect-Throw { Get-CsGitTagCommit $client 'v2.88.0' -Quiet }
        Expect-Throw { Get-CsGitTagCommit $client '--help' -Quiet }
    }
    Test-Case 'Explicit selection returns one structured object' {
        $value = @(Select-CsGitStableTag $client -Tag 'v2.0.0' -Quiet)
        Require-True ($value.Count -eq 1 -and $value[0].Tag -eq 'v2.0.0' -and $value[0].Version -eq '2.0.0' -and $value[0].Commit -eq $firstCommit) 'Selection contract failed.'
    }
    Test-Case 'V1 and prerelease selections are rejected for V2' {
        Expect-Throw { Select-CsGitStableTag $client -Tag 'v1.99.0' -Quiet }
        Expect-Throw { Select-CsGitStableTag $client -Tag 'v2.99.0-beta.1' -Quiet }
    }
    Test-Case 'Prompt accepts numbered selection after empty and invalid input' {
        & {
            $script:CsGitTestAnswers = New-Object 'System.Collections.Generic.Queue[string]'
            foreach ($answer in @('','999','not-a-tag','1')) { $script:CsGitTestAnswers.Enqueue($answer) }
            function Read-Host {
                param([string]$Prompt)
                if (-not $script:CsGitTestAnswers.Count) { throw 'Prompt consumed too many answers.' }
                return $script:CsGitTestAnswers.Dequeue()
            }
            try {
                $first = @(Get-CsGitStableTags $client -Count 1 -Quiet)[0]
                $result = Select-CsGitStableTag $client -Quiet
                Require-True ($result.Tag -eq $first -and $script:CsGitTestAnswers.Count -eq 0) 'Numbered prompt selection failed.'
            }
            finally { Remove-Variable CsGitTestAnswers -Scope Script -ErrorAction SilentlyContinue }
        }
    }
    Test-Case 'Prompt accepts version without v prefix' {
        & {
            function Read-Host { param([string]$Prompt) return '2.0.0' }
            $result = Select-CsGitStableTag $client -Quiet
            Require-True ($result.Tag -eq 'v2.0.0') 'Version normalisation failed.'
        }
    }
    Test-Case 'Prompt Q cancels before checkout' {
        & {
            function Read-Host { param([string]$Prompt) return 'q' }
            Expect-Throw { Select-CsGitStableTag $client -Quiet } 'cancelled'
        }
    }

    LogInfo '--- Detached checkout and tracked restoration ---' -ForegroundColor Cyan
    Test-Case 'Detached checkout verifies full commit and emits no output' {
        $value = @(Set-CsGitDetachedCommit $client $lastCommit -Quiet)
        Require-True ($value.Count -eq 0) 'Checkout emitted output.'
        $head = Invoke-FixtureGit $client @('rev-parse','HEAD')
        $branch = Invoke-FixtureGit $client @('rev-parse','--abbrev-ref','HEAD')
        Require-True ($head -eq $lastCommit -and $branch -eq 'HEAD') 'Checkout not detached at requested commit.'
    }
    Test-Case 'Short and nonexistent commit IDs are rejected' {
        Expect-Throw { Set-CsGitDetachedCommit $client '1234567' -Quiet } 'full commit ID'
        Expect-Throw { Set-CsGitDetachedCommit $client ('f' * 40) -Quiet }
    }
    $clientTracked = Join-Path $client 'tracked.txt'
    $untracked = Join-Path $client 'keep-untracked.txt'
    [IO.File]::WriteAllText($untracked,'keep')
    Test-Case 'Clean restoration is repeatable and preserves untracked file' {
        $value = @(Restore-CsGitTrackedFiles $client -Quiet)
        Require-True ($value.Count -eq 0 -and (Test-Path -LiteralPath $untracked)) 'Clean restore changed untracked data or leaked output.'
    }
    Test-Case 'Dirty tracked files require explicit discard consent' {
        [IO.File]::WriteAllText($clientTracked,'local edit')
        Expect-Throw { Restore-CsGitTrackedFiles $client -Quiet } 'DiscardChanges required'
        Require-True ([IO.File]::ReadAllText($clientTracked) -eq 'local edit') 'Edit discarded without consent.'
    }
    Test-Case 'Explicit restoration discards staged and unstaged edits' {
        Invoke-FixtureGit $client @('add','tracked.txt') | Out-Null
        [IO.File]::WriteAllText($clientTracked,'another edit')
        $value = @(Restore-CsGitTrackedFiles $client -DiscardChanges -Quiet)
        $status = Invoke-FixtureGit $client @('status','--porcelain','--untracked-files=no')
        Require-True ($value.Count -eq 0 -and -not $status -and (Test-Path -LiteralPath $untracked)) 'Restoration contract failed.'
    }
    Test-Case 'Existing index lock causes failure and is never automatically deleted' {
        $lock = Join-Path $client '.git\index.lock'
        [IO.File]::WriteAllText($clientTracked,'lock probe edit')
        [IO.File]::WriteAllText($lock,'test-owned lock')
        try {
            Expect-Throw { Restore-CsGitTrackedFiles $client -DiscardChanges -Quiet } 'Git exited with code'
            Require-True (Test-Path -LiteralPath $lock) 'Library deleted the lock.'
        }
        finally {
            # This test created this lock; no real Git operation owns it.
            Remove-Item -LiteralPath $lock -Force -ErrorAction SilentlyContinue
            Invoke-FixtureGit $client @('reset','--hard','HEAD') | Out-Null
        }
    }
    Test-Case 'Source fixture remains at original final commit' {
        Require-True ((Invoke-FixtureGit $source @('rev-parse','HEAD')) -eq $lastCommit) 'Source fixture unexpectedly changed.'
    }
}
catch {
    Assert-Check 'Test suite setup/execution' $false $_.Exception.Message
    LogException 'Test-CsLib-Git failed' -ErrorRecord $_ -Show
}
finally {
    Set-Location -LiteralPath $originalLocation.Path
    foreach ($name in $savedGitEnvironment.Keys) {
        $SavedValue = $savedGitEnvironment[$Name]
        if ([string]::IsNullOrEmpty($SavedValue)) {
            Remove-Item -LiteralPath ("Env:" + $Name) -ErrorAction SilentlyContinue
        }
        else {
            [Environment]::SetEnvironmentVariable($name,$savedGitEnvironment[$name],'Process')
        }
    }
    if ($KeepScratch) { LogWarning "Scratch retained: $testDir" }
    elseif (Test-Path -LiteralPath $testDir) {
        try { Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction Stop }
        catch { Assert-Check 'Scratch cleanup' $false $_.Exception.Message }
    }
}
LogInfo '=== Summary ===' -ForegroundColor Cyan
LogInfo ('Passed: {0}   Failed: {1}' -f $script:PassCount,$script:FailCount)
foreach ($failure in $script:Failures) { LogError "  FAILED: $failure" }
$scriptLeaf = Split-Path -Path $PSCommandPath -Leaf
if ($script:FailCount -gt 0) {
    LogError "$scriptLeaf finished with $($script:FailCount) failure(s). Log: $logfile"
    exit 1
}
LogInfo "$scriptLeaf finished: all checks passed. Log: $logfile" -ForegroundColor Green
exit 0
