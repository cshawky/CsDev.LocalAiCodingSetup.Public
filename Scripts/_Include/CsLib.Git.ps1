#Requires -Version 5.1
<#
.SYNOPSIS
    Reusable Git helpers for CsLib. Dot-source via CsLib.All-Modules.ps1.
.DESCRIPTION
    Uses CsLib LogInfo and LogWarning; logging never contaminates return values.
    Every command uses an explicit repository path; caller location is preserved.
    No automatic lock removal, process termination, git clean or forced tag update.
    Restore-CsGitTrackedFiles requires explicit -DiscardChanges consent.
    Functions throw on native command failure; they never exit the calling script.
.NOTES
    Version: 1.1.0
    Author: CShawky
    Last Modified: 2026-11-25
    Windows PowerShell 5.1 compatible. No initialisation or network activity on load.
#>

function Invoke-CsGit {
    <# Return stdout as text. Stderr is logged separately; nonzero exit throws.
       Use -ShowOutput for mutating commands; it logs stdout and returns nothing.
       Arguments must be supplied as individual array elements, not shell text.
       Do not put secrets in arguments: command text is logged. #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory=$true)][string]$RepositoryPath,
        [Parameter(Mandatory=$true)][string[]]$Arguments,
        [switch]$ShowOutput,
        [switch]$Quiet
    )
    $gitCommand = Get-Command git -CommandType Application -ErrorAction Stop | Select-Object -First 1
    if (-not (Test-Path -LiteralPath $RepositoryPath -PathType Container)) {
        throw "Git repository directory does not exist: $RepositoryPath"
    }
    $stderrFile = [IO.Path]::GetTempFileName()
    $previousPreference = $ErrorActionPreference
    try {
        #LogInfo "Executing Git in '$RepositoryPath': $($Arguments -join ' ')" -Quiet:$Quiet
        # PS 5.1 can represent native stderr as ErrorRecord objects. Capture it
        # separately and decide success using the native exit code, not stderr.
        $ErrorActionPreference = 'Continue'
        $stdout = @(& $gitCommand.Source -C $RepositoryPath @Arguments 2> $stderrFile)
        $code = $LASTEXITCODE
        $ErrorActionPreference = $previousPreference
        $stderr = [IO.File]::ReadAllText($stderrFile).Trim()
        $text = ($stdout -join "`n").Trim()
        if ($stderr) { LogInfo $stderr -Quiet:$Quiet }
        if ($code -ne 0) { throw "Git exited with code ${code}: $($Arguments -join ' ')`n$stderr" }
        if ($ShowOutput) {
            if ($text) { LogInfo $text -Quiet:$Quiet }
            LogInfo 'PASS  Git command' -ForegroundColor Green -Quiet:$Quiet
        }
        else { return $text }
    }
    finally {
        $ErrorActionPreference = $previousPreference
        if (Test-Path -LiteralPath $stderrFile) {
            Remove-Item -LiteralPath $stderrFile -Force -ErrorAction SilentlyContinue
        }
    }
}

function Assert-CsGitRepositoryRoot {
    <# Require the supplied path to be the working-tree root, not a subfolder. #>
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][string]$RepositoryPath, [switch]$Quiet)
    $root = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('rev-parse','--show-toplevel') -Quiet:$Quiet
    $expected = (Resolve-Path -LiteralPath $RepositoryPath -ErrorAction Stop).Path.TrimEnd('\','/')
    if ([IO.Path]::GetFullPath($root).TrimEnd('\','/') -ine $expected) {
        throw "Expected repository root '$expected'; Git reports '$root'."
    }
}

function Update-CsGitTags {
    <# Fetch tags without force, pruning, resetting or checkout. #>
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][string]$RepositoryPath, [string]$Remote='origin', [switch]$Quiet)
    if ($Remote.StartsWith('-')) { throw 'Remote cannot start with a dash.' }
    Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('fetch',$Remote,'--tags') -ShowOutput -Quiet:$Quiet
}

function Get-CsGitStableTags {
    <# Return tag strings in descending Git creator-date order.
       Lightweight tags use commit date, not release publication date.
       This validates tag naming only, not publication status or signatures.
       Count=0 returns all matching tags. MajorVersion is reusable across projects. #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory=$true)][string]$RepositoryPath,
        [ValidateRange(0,2147483647)][int]$MajorVersion=2,
        [ValidateRange(0,2147483647)][int]$Count=0,
        [switch]$Quiet
    )
    $text = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('tag','--list',"v$MajorVersion.*",'--sort=-creatordate') -Quiet:$Quiet
    $pattern = '^v' + $MajorVersion + '\.[0-9]+\.[0-9]+$'
    $tags = @($text -split '\r?\n' | Where-Object { $_ -cmatch $pattern })
    if ($Count -gt 0) { $tags | Select-Object -First $Count }
    else { $tags }
}

function Get-CsGitTagCommit {
    <# Resolve an exact tag to its peeled full commit ID. #>
    [CmdletBinding()]
    [OutputType([string])]
    param([Parameter(Mandatory=$true)][string]$RepositoryPath,
          [Parameter(Mandatory=$true)][string]$Tag, [switch]$Quiet)
    if ($Tag -notmatch '^v[0-9]+\.[0-9]+\.[0-9]+$') { throw "Unsupported stable tag name: $Tag" }
    Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('rev-parse','--verify',"refs/tags/$Tag^{commit}") -Quiet:$Quiet
}

function Select-CsGitStableTag {
    <# Display recent tags and prompt, or validate an explicit tag.
       Returns one object: Tag, Version, Commit. No checkout is performed.
       Q cancels by throwing; empty input never chooses a default. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][string]$RepositoryPath,
        [ValidateRange(0,2147483647)][int]$MajorVersion=2,
        [ValidateRange(1,100)][int]$Count=5,
        [string]$Tag,
        [switch]$IncludeDev,
        [switch]$Quiet
    )
    $tags = @(Get-CsGitStableTags -RepositoryPath $RepositoryPath -MajorVersion $MajorVersion -Quiet:$Quiet)
    if (-not $tags.Count) { throw "No stable V$MajorVersion tags found." }
    $recent = @($tags | Select-Object -First $Count)
    LogInfo "=== Source selection: V$MajorVersion tags and optional Dev ===" -ForegroundColor Cyan
    $devCommit = $null
    if ($IncludeDev) {
        $devCommit = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('rev-parse','--verify','refs/remotes/origin/dev^{commit}') -Quiet:$Quiet
        $devDate = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('show','-s','--format=%cI',$devCommit) -Quiet:$Quiet
        LogInfo "D. Latest Dev  $devDate  $($devCommit.Substring(0,10))" -ForegroundColor Yellow
    }
    for ($i=0; $i -lt $recent.Count; $i++) {
        $sha = Get-CsGitTagCommit -RepositoryPath $RepositoryPath -Tag $recent[$i] -Quiet
        $tagDate = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('for-each-ref','--format=%(creatordate:iso8601-strict)',"refs/tags/$($recent[$i])") -Quiet:$Quiet
        LogInfo ('{0}. {1}  {2}  {3}' -f ($i+1),$recent[$i],$tagDate,$sha.Substring(0,10))
    }
    while (-not $Tag) {
        $answer = (Read-Host "Select 1-$($recent.Count), enter a V$MajorVersion tag, D for Latest Dev (if displayed), or Q to cancel").Trim()
        if ($answer -ieq 'q') { throw 'Tag selection cancelled by user.' }
        if ($IncludeDev -and $answer -imatch '^(d|dev|latest dev)$') { $Tag='dev'; break }
        $number = 0
        if ([int]::TryParse($answer,[ref]$number)) {
            if ($number -ge 1 -and $number -le $recent.Count) { $Tag=$recent[$number-1] }
            else { LogWarning 'Selection is outside the displayed range.' }
        }
        else {
            if ($answer -match '^[0-9]+\.[0-9]+\.[0-9]+$') { $answer='v'+$answer }
            if ($answer -cin $tags) { $Tag=$answer }
            else { LogWarning 'Enter an existing stable tag or a displayed number. No empty-input default.' }
        }
    }
    if ($IncludeDev -and $Tag -ieq 'dev') {
        return [pscustomobject]@{ Tag='dev'; Version=('0.0.0-dev-' + $devCommit.Substring(0,12)); Commit=$devCommit; Kind='Dev'; Ref='refs/remotes/origin/dev'; Date=$devDate }
    }
    if ($Tag -cnotin $tags) { throw "Not an available stable V$MajorVersion tag: $Tag" }
    $sha = Get-CsGitTagCommit -RepositoryPath $RepositoryPath -Tag $Tag -Quiet:$Quiet
    [pscustomobject]@{ Tag=$Tag; Version=$Tag.Substring(1); Commit=$sha; Kind='Release'; Ref=('refs/tags/' + $Tag) }
}

function Restore-CsGitTrackedFiles {
    <# Destructive opt-in: discard staged/unstaged tracked changes at HEAD.
       No git clean. Reset can remove untracked items obstructing tracked paths.
       Does not remove index.lock or kill Git processes. #>
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][string]$RepositoryPath,
          [switch]$DiscardChanges, [switch]$Quiet)
    $changes = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('status','--porcelain','--untracked-files=no') -Quiet:$Quiet
    if ($changes) {
        if (-not $DiscardChanges) { throw "Tracked changes exist. Explicit -DiscardChanges required.`n$changes" }
        LogWarning "Discarding tracked changes in read-only clone:`n$changes" -Quiet:$Quiet
        Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('reset','--hard','HEAD') -ShowOutput -Quiet:$Quiet
    }
}

function Set-CsGitDetachedCommit {
    <# Check out a pinned commit without force or implicit reset. #>
    [CmdletBinding()]
    param([Parameter(Mandatory=$true)][string]$RepositoryPath,
          [Parameter(Mandatory=$true)][string]$Commit, [switch]$Quiet)
    if ($Commit -notmatch '^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$') { throw 'A full commit ID is required.' }
    Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('checkout','--detach',$Commit) -ShowOutput -Quiet:$Quiet
    $actual = Invoke-CsGit -RepositoryPath $RepositoryPath -Arguments @('rev-parse','HEAD') -Quiet:$Quiet
    if ($actual -ine $Commit) { throw "Checkout verification failed: expected $Commit; found $actual" }
}
