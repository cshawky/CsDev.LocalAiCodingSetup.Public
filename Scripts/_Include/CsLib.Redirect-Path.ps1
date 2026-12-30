<#
.SYNOPSIS
    Redirect folders and files with junctions and symbolic links.

.DESCRIPTION
    Lets an application keep using its original path while the data lives somewhere
    else. For example, redirect ~\.claude to C:\Dev\Agents\ClaudeHome.

    Public functions:

        Get-RedirectPath   Inspect a source path and report its redirect status.
        Set-RedirectPath   Create, repair or validate a redirect.

    Design rules:

        -LinkType Junction        folders only
        -LinkType SymbolicLink    files only
        The caller must state the link type. Nothing is guessed.

        Existing correct link      no action (idempotent)
        Existing incorrect link    error, nothing is changed
        Source and destination     error unless -BackupSource and/or -BackupDest
        both hold real data        is given
        Any failure                completed steps are rolled back
        Supports -WhatIf, -Confirm and -Quiet

    Result handling:

        Set-RedirectPath logs failures with LogError and, with -PassThru, returns a
        result object (Success, Action, Message, BackupPaths). Use -ErrorAction Stop
        to turn a failure into a terminating error.

.EXAMPLE
    # Folder: move ~\.claude to the Dev tree, leaving a junction behind.
    Set-RedirectPath -Source "$env:USERPROFILE\.claude" `
                     -Destination 'C:\Dev\Agents\ClaudeHome' `
                     -LinkType Junction

.EXAMPLE
    # File: both exist, keep the destination and rename the source to a backup.
    Set-RedirectPath -Source "$env:USERPROFILE\.claude.json" `
                     -Destination 'C:\Dev\_Private\_Local\claude.json' `
                     -LinkType SymbolicLink -BackupSource -PassThru

.NOTES
    Version:        1.1.1
    Author:         CShawky
    Created:        2026-10-11
    Last Modified:  2026-11-22
    Changes:        1.1.1 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    1.1.0 Reformatted. Hardened: dangling links, relative and \??\ link
                          targets, hard links, nested paths, link-type checks, rollback,
                          post-create verification, no -Force on link creation.
                          Fixed -BackupDest (now moves the source into place).
                          Fixed shared $scriptName variable being overwritten.
                          Logging now comes only from CsLib.All-Modules.ps1.
                    1.0.0 Initial version
#>

#region Dependencies
#-------------------------------------------------------------------------------
# Logging (LogInfo, LogWarning, LogError) comes from CsLib.All-Modules.ps1, which
# normally loads this file. When this file is run on its own, load that library (it
# loads this file as a component) and stop. Re-dot-sourcing this file later, to pick
# up edits, skips this block and reloads normally.
#-------------------------------------------------------------------------------
if (-not (Get-Command -Name 'LogInfo' -ErrorAction SilentlyContinue)) {

    $RedirectPathMasterLib = Join-Path -Path $PSScriptRoot -ChildPath 'CsLib.All-Modules.ps1'

    if (-not (Test-Path -LiteralPath $RedirectPathMasterLib)) {
        throw "CsLib.Redirect-Path.ps1 needs CsLib.All-Modules.ps1 in '$PSScriptRoot'."
    }

    . $RedirectPathMasterLib
    Remove-Variable -Name 'RedirectPathMasterLib' -ErrorAction SilentlyContinue
    return
}
#endregion Dependencies

#region Private helpers
#-------------------------------------------------------------------------------
# Internal helpers. They are visible after dot-sourcing but are not part of the
# public interface and may change.
#-------------------------------------------------------------------------------

function Resolve-RedirectFullPath {
    <#
    .SYNOPSIS
        Return a normalised absolute path (no trailing slash except for a drive root).
    .DESCRIPTION
        Expands %VARS% and ~, resolves relative paths against the PowerShell location
        (or -BasePath), collapses . and .., and never touches the disk.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path,

        [string]$BasePath
    )

    $text = [Environment]::ExpandEnvironmentVariables($Path.Trim().Trim('"'))

    if ($BasePath -and -not [IO.Path]::IsPathRooted($text)) {
        $text = Join-Path -Path $BasePath -ChildPath $text
    }

    $full = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($text)
    $full = [IO.Path]::GetFullPath($full)

    $root = [IO.Path]::GetPathRoot($full)
    if ($full.Length -gt $root.Length) {
        $full = $full.TrimEnd('\', '/')
    }

    $full
}

function Test-RedirectSamePath {
    [CmdletBinding()]
    param(
        [string]$Left,
        [string]$Right
    )

    [string]::Equals($Left, $Right, [StringComparison]::OrdinalIgnoreCase)
}

function Test-RedirectIsUnder {
    <# True when Path is inside Parent (not equal to it). #>
    [CmdletBinding()]
    param(
        [string]$Path,
        [string]$Parent
    )

    $prefix = $Parent.TrimEnd('\') + '\'
    $Path.StartsWith($prefix, [StringComparison]::OrdinalIgnoreCase)
}

function Get-RedirectItem {
    <#
    .SYNOPSIS
        Get a file or folder, including dangling links. Returns $null if nothing is there.
    .DESCRIPTION
        Test-Path returns $false for a link whose target is missing, which would make
        a broken redirect look like "source does not exist". This helper does not.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $item = Get-Item -LiteralPath $Path -Force -ErrorAction SilentlyContinue
    if ($item) { return $item }

    # Fall back to listing the parent, which does see dangling links.
    $parent = Split-Path -Path $Path -Parent
    $leaf   = Split-Path -Path $Path -Leaf

    if ($parent -and (Test-Path -LiteralPath $parent -PathType Container)) {
        return Get-ChildItem -LiteralPath $parent -Force -ErrorAction SilentlyContinue |
            Where-Object { $_.Name -eq $leaf } |
            Select-Object -First 1
    }

    $null
}

function Test-RedirectIsFolder {
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Item)

    $directory = [IO.FileAttributes]::Directory
    (($Item.Attributes -band $directory) -eq $directory)
}

function Test-RedirectIsLink {
    <# True for junctions and symbolic links only. Hard links are ordinary files. #>
    [CmdletBinding()]
    param([Parameter(Mandatory)]$Item)

    @('Junction', 'SymbolicLink') -contains [string]$Item.LinkType
}

function ConvertFrom-RedirectLinkTarget {
    <#
    .SYNOPSIS
        Turn a link's reported Target into a normalised absolute path.
    .DESCRIPTION
        Handles Target arrays, \??\ and \\?\ prefixes, and relative targets (which are
        relative to the link's folder, not the current directory).
    #>
    [CmdletBinding()]
    param(
        $Target,

        [Parameter(Mandatory)]
        [string]$LinkPath
    )

    $text = [string]($Target | Select-Object -First 1)
    if ([string]::IsNullOrWhiteSpace($text)) { return $null }

    if ($text -match '^(\\\?\?\\|\\\\\?\\)UNC\\(.*)$') {
        $text = '\\' + $Matches[2]
    }
    elseif ($text -match '^(\\\?\?\\|\\\\\?\\)(.*)$') {
        $text = $Matches[2]
    }

    try {
        Resolve-RedirectFullPath -Path $text -BasePath (Split-Path -Path $LinkPath -Parent)
    }
    catch {
        $text
    }
}

function Confirm-RedirectKind {
    <# Throw if an existing item does not suit the requested link type. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Item,
        [Parameter(Mandatory)][string]$LinkType,
        [Parameter(Mandatory)][string]$Label
    )

    $isFolder = Test-RedirectIsFolder -Item $Item

    if ($LinkType -eq 'Junction' -and -not $isFolder) {
        throw "$Label '$($Item.FullName)' is a file, but -LinkType Junction is for folders. Use SymbolicLink for files."
    }
    if ($LinkType -eq 'SymbolicLink' -and $isFolder) {
        throw "$Label '$($Item.FullName)' is a folder, but -LinkType SymbolicLink is for files. Use Junction for folders."
    }
}

function Confirm-RedirectStep {
    <#
    .SYNOPSIS
        ShouldProcess wrapper: $true = do it, $false = -WhatIf (skip but keep planning),
        throws OperationCanceledException when the user declines a -Confirm prompt.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]$Cmdlet,
        [Parameter(Mandatory)][string]$Target,
        [Parameter(Mandatory)][string]$Operation,
        [bool]$IsWhatIf
    )

    if ($Cmdlet.ShouldProcess($Target, $Operation)) { return $true }
    if ($IsWhatIf) { return $false }

    throw [System.OperationCanceledException]::new('Cancelled by user.')
}

function New-RedirectBackupName {
    <# Unique backup name next to the original: <name>.backup-yyyyMMdd-HHmmss[-n] #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    $stamp = Get-Date -Format 'yyyyMMdd-HHmmss'
    $name  = '{0}.backup-{1}' -f $Path, $stamp
    $count = 1

    while (Get-RedirectItem -Path $name) {
        $name = '{0}.backup-{1}-{2}' -f $Path, $stamp, $count
        $count++
    }

    $name
}

function Invoke-RedirectRollback {
    <# Undo completed steps, newest first. Never throws; reports what it could not undo. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [System.Collections.Generic.Stack[hashtable]]$Undo
    )

    while ($Undo.Count -gt 0) {

        $step = $Undo.Pop()

        try {
            switch ($step.Op) {
                'RemoveLink' {
                    if ($step.IsFolder) { [IO.Directory]::Delete($step.Path) }
                    else                { [IO.File]::Delete($step.Path) }
                }
                'RemoveNew' { Remove-Item -LiteralPath $step.Path -Force -ErrorAction Stop }
                'Move'      { Move-Item   -LiteralPath $step.From -Destination $step.To -ErrorAction Stop }
                'Rename'    { Rename-Item -LiteralPath $step.Path -NewName $step.NewName -ErrorAction Stop }
            }
            LogWarning "Rolled back: $($step.Description)"
        }
        catch {
            LogError "Rollback failed for '$($step.Description)': $($_.Exception.Message)"
        }
    }
}
#endregion Private helpers

#region Public functions
#-------------------------------------------------------------------------------
# Get-RedirectPath
#-------------------------------------------------------------------------------
function Get-RedirectPath {
    <#
    .SYNOPSIS
        Report whether a path is a redirect and where it points.

    .PARAMETER Source
        The path an application uses (the link location).

    .PARAMETER Destination
        Optional. When supplied, IsCorrect reports whether Source links to it.

    .OUTPUTS
        PSCustomObject: Source, Exists, Kind (Missing/File/Folder), IsLink, LinkType,
        Target, TargetExists, IsCorrect.

        Exists is $true for a dangling link. IsLink is $true only for junctions and
        symbolic links, never for hard links.

    .EXAMPLE
        Get-RedirectPath -Source "$env:USERPROFILE\.claude" -Destination 'C:\Dev\Agents\ClaudeHome'
    #>
    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Source,

        [Parameter(Position = 1)]
        [string]$Destination
    )

    $fullSource = Resolve-RedirectFullPath -Path $Source
    $item       = Get-RedirectItem -Path $fullSource

    $status = [ordered]@{
        Source       = $fullSource
        Exists       = $false
        Kind         = 'Missing'
        IsLink       = $false
        LinkType     = $null
        Target       = $null
        TargetExists = $false
        IsCorrect    = $false
    }

    if ($item) {

        $status.Exists = $true
        $status.Kind   = if (Test-RedirectIsFolder -Item $item) { 'Folder' } else { 'File' }

        if (Test-RedirectIsLink -Item $item) {

            $target = ConvertFrom-RedirectLinkTarget -Target $item.Target -LinkPath $fullSource

            $status.IsLink   = $true
            $status.LinkType = [string]$item.LinkType
            $status.Target   = $target

            if ($target) {
                $status.TargetExists = [bool](Test-Path -LiteralPath $target -ErrorAction SilentlyContinue)

                if ($Destination) {
                    $expected         = Resolve-RedirectFullPath -Path $Destination
                    $status.IsCorrect = Test-RedirectSamePath -Left $expected -Right $target
                }
            }
        }
    }

    [PSCustomObject]$status
}

#-------------------------------------------------------------------------------
# Set-RedirectPath
#-------------------------------------------------------------------------------
function Set-RedirectPath {
    <#
    .SYNOPSIS
        Make Source a junction or symbolic link that points at Destination.

    .DESCRIPTION
        Source missing, Destination missing   create Destination (empty), create link
        Source missing, Destination exists    create link
        Source real,    Destination missing   move Source to Destination, create link
        Both real       (no backup switch)    error, nothing changed
        Both real       -BackupSource         rename Source to a backup, link to Destination
        Both real       -BackupDest           rename Destination to a backup, move Source
                                              into its place, create link
        Both real       both switches         rename both, create empty Destination, link
        Source is a correct link              nothing to do (a missing Destination is recreated)
        Source is any other link              error, nothing changed

        If any step fails, completed steps are undone. Close applications that use
        the Source before running, otherwise the move or rename may be refused.

    .PARAMETER Source
        The path an application uses. Becomes the link.

    .PARAMETER Destination
        Where the real data lives.

    .PARAMETER LinkType
        Junction for folders, SymbolicLink for files. Symbolic links need an elevated
        prompt or Windows Developer Mode.

    .PARAMETER BackupSource
        When both exist, rename Source to <Source>.backup-<timestamp>.

    .PARAMETER BackupDest
        When both exist, rename Destination to <Destination>.backup-<timestamp>
        and move Source into its place.

    .PARAMETER Quiet
        Suppress information messages. Warnings and errors still display.

    .PARAMETER PassThru
        Return a result object: Source, Destination, LinkType, Success, Action,
        Message, BackupPaths, WhatIf.

    .EXAMPLE
        Set-RedirectPath -Source "$env:USERPROFILE\.claude" -Destination 'C:\Dev\Agents\ClaudeHome' -LinkType Junction

    .EXAMPLE
        Set-RedirectPath -Source $src -Destination $dst -LinkType SymbolicLink -BackupDest -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'Medium')]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [ValidateNotNullOrEmpty()]
        [string]$Source,

        [Parameter(Mandatory, Position = 1)]
        [ValidateNotNullOrEmpty()]
        [string]$Destination,

        [Parameter(Mandatory)]
        [ValidateSet('Junction', 'SymbolicLink')]
        [string]$LinkType,

        [switch]$BackupSource,
        [switch]$BackupDest,
        [switch]$Quiet,
        [switch]$PassThru
    )

    # Failures are collected by the catch blocks below. Remember the caller's
    # preference so -ErrorAction Stop still produces a terminating error.
    $callerErrorAction = $ErrorActionPreference
    $ErrorActionPreference = 'Stop'

    $cmdlet   = $PSCmdlet
    $isWhatIf = [bool]$WhatIfPreference
    $undo     = [System.Collections.Generic.Stack[hashtable]]::new()
    $backups  = [System.Collections.Generic.List[string]]::new()
    $failed   = $false

    $result = [ordered]@{
        Source      = $Source
        Destination = $Destination
        LinkType    = $LinkType
        Success     = $false
        Action      = 'None'
        Message     = ''
        BackupPaths = @()
        WhatIf      = $isWhatIf
    }

    #---------------------------------------------------------------------------
    # Step helpers. They use $src, $dst, $undo and $backups from this scope.
    #---------------------------------------------------------------------------
    function Write-Info {
        param([string]$Message)
        LogInfo $Message -Quiet:$Quiet
    }

    function Approve-Step {
        param([string]$Target, [string]$Operation)
        Confirm-RedirectStep -Cmdlet $cmdlet -Target $Target -Operation $Operation -IsWhatIf $isWhatIf
    }

    function New-ParentFolder {
        param([string]$Path)

        $parent = Split-Path -Path $Path -Parent
        if ($parent -and -not (Test-Path -LiteralPath $parent)) {
            if (Approve-Step $parent 'Create parent folder') {
                [void][IO.Directory]::CreateDirectory($parent)
            }
        }
    }

    function New-Placeholder {
        param([string]$Path)

        $what = if ($LinkType -eq 'Junction') { 'folder' } else { 'file' }

        if (Approve-Step $Path "Create empty destination $what") {
            New-ParentFolder $Path
            if ($LinkType -eq 'Junction') { [void][IO.Directory]::CreateDirectory($Path) }
            else                          { [IO.File]::Create($Path).Dispose() }

            $undo.Push(@{
                Op          = 'RemoveNew'
                Path        = $Path
                Description = "remove new destination '$Path'"
            })
        }
    }

    function Rename-ToBackup {
        param([string]$Path)

        $backup = New-RedirectBackupName -Path $Path
        $leaf   = Split-Path -Path $backup -Leaf
        $old    = Split-Path -Path $Path -Leaf

        if (Approve-Step $Path "Rename to '$leaf'") {
            Rename-Item -LiteralPath $Path -NewName $leaf

            $undo.Push(@{
                Op          = 'Rename'
                Path        = $backup
                NewName     = $old
                Description = "rename '$backup' back to '$old'"
            })
        }

        $backups.Add($backup)
    }

    function Move-ToDestination {
        param([string]$From, [string]$To)

        New-ParentFolder $To

        if (Approve-Step $From "Move to '$To'") {
            try {
                Move-Item -LiteralPath $From -Destination $To
            }
            catch {
                throw "Could not move '$From' to '$To': $($_.Exception.Message) (is an application using it?)"
            }

            $undo.Push(@{
                Op          = 'Move'
                From        = $To
                To          = $From
                Description = "move '$To' back to '$From'"
            })
        }
    }

    function New-Link {
        if (Approve-Step $src "Create $LinkType to '$dst'") {
            try {
                New-Item -ItemType $LinkType -Path $src -Target $dst | Out-Null
            }
            catch {
                $hint = ''
                if ($LinkType -eq 'SymbolicLink') {
                    $hint = ' Symbolic links need an elevated prompt or Windows Developer Mode.'
                }
                throw "Could not create $LinkType '$src' -> '$dst': $($_.Exception.Message)$hint"
            }

            $undo.Push(@{
                Op          = 'RemoveLink'
                Path        = $src
                IsFolder    = ($LinkType -eq 'Junction')
                Description = "remove link '$src'"
            })
        }
    }

    #---------------------------------------------------------------------------
    # Main logic
    #---------------------------------------------------------------------------
    try {

        # 1. Normalise and validate (no changes made here)
        $src = Resolve-RedirectFullPath -Path $Source
        $dst = Resolve-RedirectFullPath -Path $Destination
        $result.Source      = $src
        $result.Destination = $dst

        if (Test-RedirectSamePath -Left $src -Right $dst) {
            throw 'Source and Destination are the same path.'
        }
        if (Test-RedirectIsUnder -Path $dst -Parent $src) {
            throw "Destination '$dst' is inside Source '$src'."
        }
        if (Test-RedirectIsUnder -Path $src -Parent $dst) {
            throw "Source '$src' is inside Destination '$dst', which would create a loop."
        }
        if ($LinkType -eq 'Junction' -and $dst.StartsWith('\\')) {
            throw 'A junction cannot point to a network (UNC) path. Use a local path.'
        }

        foreach ($path in @($src, $dst)) {
            $root = [IO.Path]::GetPathRoot($path)
            if (-not $root) { throw "'$path' is not an absolute path." }
            if ($path.Length -le $root.Length) { throw "'$path' is a drive root and cannot be redirected." }
            if (-not $path.StartsWith('\\') -and -not (Test-Path -LiteralPath $root)) {
                throw "Drive '$root' is not available."
            }
        }

        # 2. Inspect current state
        $srcItem   = Get-RedirectItem -Path $src
        $dstItem   = Get-RedirectItem -Path $dst
        $srcIsLink = [bool]($srcItem -and (Test-RedirectIsLink -Item $srcItem))

        if ($dstItem -and (Test-RedirectIsLink -Item $dstItem) -and -not (Test-Path -LiteralPath $dst)) {
            throw "Destination '$dst' is a broken link. Remove or repair it first."
        }

        $action   = ''
        $needLink = $true

        # 3. Decide and act
        if ($srcIsLink) {

            # Existing link: leave it alone if correct, otherwise stop.
            $needLink = $false
            $status   = Get-RedirectPath -Source $src -Destination $dst

            if (-not $status.IsCorrect) {
                throw "Source is already a $($status.LinkType) pointing to '$($status.Target)'. Remove it or choose another destination."
            }
            if ($status.LinkType -ne $LinkType) {
                LogWarning "Source is a $($status.LinkType) to the right place, but $LinkType was requested. Left as is."
            }

            if ($status.TargetExists) {
                $action = 'NoChange'
            }
            else {
                New-Placeholder $dst
                $action = 'DestinationRepaired'
            }
        }
        elseif (-not $srcItem) {

            # Source missing
            New-ParentFolder $src

            if ($dstItem) {
                Confirm-RedirectKind -Item $dstItem -LinkType $LinkType -Label 'Destination'
                $action = 'LinkCreated'
            }
            else {
                New-Placeholder $dst
                $action = 'DestinationCreatedAndLinked'
            }
        }
        else {

            # Source holds real data
            Confirm-RedirectKind -Item $srcItem -LinkType $LinkType -Label 'Source'

            if (-not $dstItem) {
                Move-ToDestination -From $src -To $dst
                $action = 'MovedAndLinked'
            }
            else {
                Confirm-RedirectKind -Item $dstItem -LinkType $LinkType -Label 'Destination'

                if (-not $BackupSource -and -not $BackupDest) {
                    throw 'Source and Destination both exist. Use -BackupSource to keep the destination and rename the source, or -BackupDest to rename the destination and move the source into its place.'
                }

                if ($BackupSource -and $BackupDest) {
                    Rename-ToBackup $src
                    Rename-ToBackup $dst
                    New-Placeholder $dst
                    $action = 'BackedUpBothAndLinked'
                }
                elseif ($BackupSource) {
                    Rename-ToBackup $src
                    $action = 'BackedUpSourceAndLinked'
                }
                else {
                    Rename-ToBackup $dst
                    Move-ToDestination -From $src -To $dst
                    $action = 'BackedUpDestAndLinked'
                }
            }
        }

        # 4. Create the link and verify it
        if ($needLink) {
            New-Link

            if (-not $isWhatIf) {
                $check = Get-RedirectPath -Source $src -Destination $dst
                if (-not $check.IsCorrect) {
                    throw "Verification failed: '$src' does not resolve to '$dst'."
                }
            }
        }

        # 5. Report
        $result.Success = $true
        $result.Action  = $action

        $result.Message = switch ($action) {
            'NoChange'                    { 'Redirect already exists.' }
            'DestinationRepaired'         { 'Redirect existed but its destination was missing; destination recreated.' }
            'LinkCreated'                 { 'Redirect created to existing destination.' }
            'DestinationCreatedAndLinked' { 'Destination created and redirect created.' }
            'MovedAndLinked'              { 'Source moved to destination and redirect created.' }
            'BackedUpSourceAndLinked'     { 'Source backed up and redirect created to existing destination.' }
            'BackedUpDestAndLinked'       { 'Destination backed up, source moved into place and redirect created.' }
            'BackedUpBothAndLinked'       { 'Source and destination backed up, new destination created and redirect created.' }
        }

        if ($isWhatIf) { $result.Message = "WhatIf: $($result.Message) No changes were made." }

        Write-Info "$($result.Message) ($src -> $dst)"
    }
    catch [System.OperationCanceledException] {
        Invoke-RedirectRollback -Undo $undo
        $result.Action  = 'Cancelled'
        $result.Message = 'Cancelled by user. Completed steps were rolled back.'
        LogWarning $result.Message
    }
    catch {
        Invoke-RedirectRollback -Undo $undo
        $failed         = $true
        $result.Success = $false
        $result.Action  = 'Failed'
        $result.Message = $_.Exception.Message
        LogError "Redirect failed for '$Source': $($result.Message)"
    }
    finally {
        $result.BackupPaths = @($backups)
    }

    if ($failed -and $callerErrorAction -eq 'Stop') {
        throw $result.Message
    }

    if ($PassThru) {
        [PSCustomObject]$result
    }
}
#endregion Public functions

#-------------------------------------------------------------------------------
# Library initialisation
#-------------------------------------------------------------------------------
$RedirectPathLibName = if ($PSCommandPath) { Split-Path -Path $PSCommandPath -Leaf } else { 'CsLib.Redirect-Path.ps1' }
LogInfo "$RedirectPathLibName loaded successfully"
Remove-Variable -Name 'RedirectPathLibName' -ErrorAction SilentlyContinue

#-------------------------------------------------------------------------------
# End of Script Library
#-------------------------------------------------------------------------------
