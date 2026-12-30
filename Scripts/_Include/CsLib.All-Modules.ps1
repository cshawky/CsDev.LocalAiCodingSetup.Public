#Requires -Version 5.1
<#
.SYNOPSIS
    Master script library: dev paths, logging and shared helpers.

.DESCRIPTION
    Dot-source this library from a script to get:

        Paths      $CsDev_Base, $CsDev_Config, $CsDev_Scripts, $CsDev_Private, ...
        Logging    LogInfo, LogWarning, LogError, LogException, LogWrite, LogPaths
        Helpers    Test-IsAdmin, EnsureDirectory, RemoveFileObject, RemoveZoneIdentifier, SetUserEnvVarIfChanged,
                   Test-CommandAvailable, Invoke-NativeCommand, Pause
        Modules    CsLib.App-Install.ps1, CsLib.Redirect-Path.ps1, CsLib.Git.ps1,
                   CsLib.Process.ps1 and CsLib.Elevation.ps1 (loaded from this folder)

    Location:  $CsDev_Base\_Config\Scripts\_Include
    Scripts:   $CsDev_Base\_Config\Scripts
    Include:   _Config\Scripts\_Templates\Managed-Include-CsLib.All-Modules.ps1
    Template:  _Config\Scripts\_Templates\PowershellTemplate.ps1

    Logging rules:
        Log* functions write to the console (Write-Host) and to the log file. They never
        write to the output stream, so they are safe inside functions that return values.
        -Quiet writes to the log file only. A logging failure never stops a script.
        The log file is <CsDev_Base>\Temp\Log\<MainScriptName>.log and starts fresh on
        each run (set $LogAppend = $true before loading to keep history).

    How $CsDev_Base is found (first match wins):
        1. Environment variable CsDev_Base (explicit override)
        2. The folder that contains the _Config folder this library lives under
        3. <DEVDRIVE>\Dev when the DEVDRIVE environment variable is set

    Compatibility:
        IsAdmin -> Test-IsAdmin. LogMessage, LogWarn, WriteInfo and the WriteWarning
        alias have been removed: use LogInfo and LogWarning.

.NOTES
    Version:        2.0.9
    Author:         CShawky
    Created:        2026-10-05
    Last Modified:  2026-12-28
    Changes:        2.0.9 Repair Zone.Identifier on security load failure, retry once.
                    2.0.8 Added CsLib.Package-Config.ps1
                    2.0.7 Load unmanaged-install removal helpers, refactor
                    2.0.6 Fixed: $LogAppend set by the caller is now honoured. Standard
                          header; help text matches the code.
                    2.0.5 CsDev path refactor: no-tilde folder names, CsDev_* variables.
                    2.0.4 Refactored paths and environment variables
                    2.0.3 Added CsLib.Elevation.ps1 to the include list.
                    2.0.2 Added RemoveZoneIdentifier (unblock files under a path, recursive).
                    2.0.1 Added CsLib.Git.ps1, CsLib.Process.ps1 to the include list.
                    2.0.0 Renamed from Common.ps1. Reformatted and hardened:
                          LogMessage no longer exits; Log* no longer write to the output
                          stream; log folder created before first write; IsAdmin fixed;
                          RemoveFileObject returns one boolean; undefined names fixed
                          ($SettingsPath, LogWarn, WriteInfo, WriteWarning); $scriptName
                          is no longer overwritten; Colibri spelling fixed (old names
                          kept); $CsDev_Base found by locating _Config; components load
                          from this folder; EnsureSymbolicLink delegates to Set-RedirectPath.
                    1.0.1 Common.ps1 as CsLib.All-Modules
    Test script:    Test.CsLib.All-Modules.ps1
#>

#region Dev base path

#-------------------------------------------------------------------------------
$CsLibVersion = '2.0.9'
# Components live in the same folder as this library.
$CsLibComponents = @(
    'CsLib.App-Install.ps1',
    'CsLib.App-Uninstall.ps1',
    'CsLib.Elevation.ps1',
    'CsLib.Git.ps1',
    'CsLib.Package-Config.ps1',
    'CsLib.Process.ps1',
    'CsLib.Redirect-Path.ps1',
    'CsLib.VisualStudio.ps1'
)

#-------------------------------------------------------------------------------
function Get-DevBasePath {
    <#
    .SYNOPSIS
        Locate the Dev base folder (e.g. C:\Dev, F:\Dev). Throws if it cannot be found.
    #>
    [CmdletBinding()]
    [OutputType([string])]
    param(
        [string]$StartPath = $PSScriptRoot
    )

    # 1. Explicit override
    if ($env:CsDev_Base -and (Test-Path -LiteralPath $env:CsDev_Base -PathType Container)) {
        return (Get-Item -LiteralPath $env:CsDev_Base).FullName
    }

    # 2. Walk up from this library to the folder that contains _Config
    $dir = Get-Item -LiteralPath $StartPath -ErrorAction SilentlyContinue
    while ($dir) {
        if ($dir.Name -eq '_Config' -and $dir.Parent) {
            return $dir.Parent.FullName
        }
        $dir = $dir.Parent
    }

    # 3. Dev drive convention
    if ($env:DEVDRIVE) {
        $candidate = Join-Path -Path ($env:DEVDRIVE.TrimEnd('\') + '\') -ChildPath 'Dev'
        if (Test-Path -LiteralPath $candidate -PathType Container) {
            return $candidate
        }
    }

    throw "Cannot locate the Dev base folder from '$StartPath'. Keep this library under <Dev>\_Config, or set the CsDev_Base environment variable."
}
#endregion Dev base path

#region Globals
#-------------------------------------------------------------------------------
# Names below are used by other scripts; keep them stable.
#-------------------------------------------------------------------------------
[int]$errorCount = 0
[int]$exitCode = 0
[bool]$setDisplayLogOnExit = $false
[bool]$LogAppend = [bool]$LogAppend    # Keep the caller's value (e.g. elevated relaunch)

[string]$LibraryPath            = $PSScriptRoot                         # Folder holding this library and its components
[string]$CsDev_Base             = Get-DevBasePath                       # Where everything sits, e.g. C:\Dev
[string]$CsDev_Config           = Join-Path $CsDev_Base '_Config'       # Public repository for the development environment configuration
[string]$CsDev_Private          = Join-Path $CsDev_Base '_Private'      # Private configuration repository with user and machine settings
[string]$CsDev_Temp             = Join-Path $CsDev_Base 'Temp'          # Temporary files, scratchpad for agents
[string]$CsDev_Test             = Join-Path $CsDev_Base 'Test'          # Test files and temporary test data for agents
[string]$CsDev_Agents           = Join-Path $CsDev_Base 'Agents'        # Base folder for agent-related components
[string]$CsDev_Scripts          = Join-Path $CsDev_Config 'Scripts'     # Folder holding scripts within the configuration repository
[string]$CsDev_PrivateScripts   = Join-Path $CsDev_Private 'Scripts'    # Folder holding scripts within the configuration repository
[string]$CsDev_Models1          = Join-Path $CsDev_Base 'Models'        # Local models from Huggingface etc
[string]$CsDev_Models2          = Join-Path $CsDev_Base 'Models'        # Local models from Huggingface etc
[string]$CsDev_Servers          = Join-Path $CsDev_Base 'Servers'       # OmniRoute, Colibri, llama.cpp etc

# Colibri
[string]$Coli_Tools = Join-Path $CsDev_Servers 'Colibri\repo\c\tools'
[string]$Coli_Bin   = Join-Path $CsDev_Servers 'Colibri\bin'

# TODO Determine the best location to re-map all Ollama settings and model storage
# TODO CsDev refactor: $SettingsLocal is no longer defined. Pick its replacement, then re-enable:
#[string]$OllamaConfigPath = Join-Path $SettingsLocal 'ollama-home'

# Main script = outermost frame that has a script name (it can be empty when run
# interactively or under a debugger, so filter instead of indexing [-1] blindly).
$CallStackFrames = Get-PSCallStack | Where-Object { $_.ScriptName }
if ($CallStackFrames) {
    [string]$MainScript = $CallStackFrames[-1].ScriptName
}
else {
    [string]$MainScript = $PSCommandPath
}
[string]$MainScriptName = if ($MainScript) { [IO.Path]::GetFileNameWithoutExtension($MainScript) } else { 'interactive' }

# Log file
[string]$LogPath = Join-Path $CsDev_Temp 'Log'
[string]$LogName = $MainScriptName + '.log'
[string]$Logfile = Join-Path $LogPath $LogName
#endregion Globals

#region Logging
#-------------------------------------------------------------------------------
# LogInfo "Message"
# LogInfo "Green message" -ForegroundColor Green
# LogWarning "Message"          (yellow)
# LogError "Message"            (red)
# LogInfo "Log file only" -Quiet
# LogException "Context" -ErrorRecord $_          (log file only; add -Show for console)
#-------------------------------------------------------------------------------
function LogWrite {
    <# Core writer: timestamped line to the log file and, unless -Quiet, the console. #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Message,

        [System.ConsoleColor]$ForegroundColor,

        [switch]$Quiet
    )

    process {
        $line = ''
        if (-not [string]::IsNullOrEmpty($Message)) {
            $line = '{0}: {1}' -f (Get-Date -Format 'yyyy/MM/dd HH:mm:ss'), $Message
        }

        if ($Logfile) {
            try {
                # -WhatIf/-Confirm must never suppress or prompt for log writes
                Add-Content -LiteralPath $Logfile -Value $line -ErrorAction Stop -WhatIf:$false -Confirm:$false
            }
            catch {
                if (-not $script:CsLogFailureReported) {
                    $script:CsLogFailureReported = $true
                    Write-Host "WARNING: Cannot write to log file '$Logfile': $($_.Exception.Message)" -ForegroundColor Yellow
                }
            }
        }

        if (-not $Quiet) {
            if ($PSBoundParameters.ContainsKey('ForegroundColor')) {
                Write-Host $line -ForegroundColor $ForegroundColor
            }
            else {
                Write-Host $line
            }
        }
    }
}

function LogInfo {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Message,

        [System.ConsoleColor]$ForegroundColor,

        [switch]$Quiet
    )

    process {
        $params = @{ Message = "INFO: $Message"; Quiet = [bool]$Quiet }
        if ($PSBoundParameters.ContainsKey('ForegroundColor')) { $params.ForegroundColor = $ForegroundColor }
        LogWrite @params
    }
}

function LogWarning {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Message,

        [System.ConsoleColor]$ForegroundColor = [System.ConsoleColor]::Yellow,

        [switch]$Quiet
    )

    process {
        LogWrite -Message "WARNING: $Message" -ForegroundColor $ForegroundColor -Quiet:$Quiet
    }
}

function LogError {
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Message,

        [System.ConsoleColor]$ForegroundColor = [System.ConsoleColor]::Red,

        [switch]$Quiet
    )

    process {
        LogWrite -Message "ERROR: $Message" -ForegroundColor $ForegroundColor -Quiet:$Quiet
    }
}

function LogException {
    <# Log an exception with its type, message and script stack. File only unless -Show. #>
    [CmdletBinding()]
    param(
        [Parameter(Position = 0, ValueFromPipeline = $true, ValueFromPipelineByPropertyName = $true)]
        [AllowEmptyString()]
        [AllowNull()]
        [string]$Message,

        [System.Management.Automation.ErrorRecord]$ErrorRecord,

        [System.ConsoleColor]$ForegroundColor = [System.ConsoleColor]::Red,

        [switch]$Show
    )

    process {
        $text = "EXCEPTION: $Message"

        if ($ErrorRecord) {
            $text += " | $($ErrorRecord.Exception.GetType().Name): $($ErrorRecord.Exception.Message)"
            if ($ErrorRecord.ScriptStackTrace) {
                $text += "`n" + $ErrorRecord.ScriptStackTrace
            }
        }

        LogWrite -Message $text -ForegroundColor $ForegroundColor -Quiet:(-not $Show)
    }
}

function LogPaths {
    $list = @"
Script Library Version $CsLibVersion Tool Paths:
    Computer            $env:COMPUTERNAME
    CsDev_Base          $CsDev_Base
    CsDev_Config        $CsDev_Config
    CsDev_Scripts       $CsDev_Scripts
    CsDev_Private       $CsDev_Private
    CsDev_PrivateScripts $CsDev_PrivateScripts
    CsDev_Test          $CsDev_Test
    CsDev_Temp          $CsDev_Temp
    CsDev_Agents        $CsDev_Agents
    CsDev_Servers       $CsDev_Servers
    CsDev_Models1       $CsDev_Models1
    CsDev_Models2       $CsDev_Models2
    Coli_Tools          $Coli_Tools
    Coli_Bin            $Coli_Bin
    LogFile             $Logfile
    MainScript          $MainScript
"@
    LogInfo $list
}

function Initialize-CsLog {
    <# Create the log folder and, unless $LogAppend is set, start a fresh log file. #>
    [CmdletBinding()]
    param()

    try {
        [void][IO.Directory]::CreateDirectory($LogPath)

        if (-not $LogAppend -and (Test-Path -LiteralPath $Logfile)) {
            if (-not (RemoveFileObject -FilePath $Logfile -TimeoutSeconds 5)) {
                Write-Host "WARNING: Could not reset log file '$Logfile'; appending." -ForegroundColor Yellow
            }
        }
    }
    catch {
        Write-Host "WARNING: Log folder '$LogPath' is not available: $($_.Exception.Message)" -ForegroundColor Yellow
    }
}
#endregion Logging

#region Helper functions
#-------------------------------------------------------------------------------
function Test-IsAdmin {
    [CmdletBinding()]
    [OutputType([bool])]
    param()

    $identity  = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = [Security.Principal.WindowsPrincipal]::new($identity)
    $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)
}

# Older name. Use it as a command, NOT with operators:  if (-not (IsAdmin)) { ... }
function IsAdmin { Test-IsAdmin }

function RemoveFileObject {
    <#
    .SYNOPSIS
        Remove a file and wait for it to disappear. Returns one boolean.
    .EXAMPLE
        if (-not (RemoveFileObject $file)) { LogError "Failed to remove $file" }
    #>
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$FilePath,

        [int]$TimeoutSeconds = 20
    )

    try {
        if (Test-Path -LiteralPath $FilePath) {
            Remove-Item -LiteralPath $FilePath -Force -Confirm:$false -ErrorAction Stop
        }

        $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
        while ((Test-Path -LiteralPath $FilePath) -and (Get-Date) -lt $deadline) {
            Start-Sleep -Milliseconds 250
        }

        return (-not (Test-Path -LiteralPath $FilePath))
    }
    catch {
        LogException "Failed to remove file: $FilePath" -ErrorRecord $_
        return $false
    }
}

function RemoveZoneIdentifier {
    <#
    .SYNOPSIS
        Remove the Zone.Identifier (Mark of the Web) stream from files, so they are not blocked.
    .DESCRIPTION
        Processes every file under -Path, including sub folders. Files without the stream are
        left alone. Returns $true if every file that needed it was unblocked.
    .PARAMETER Path
        Folder to process. Defaults to the current working directory.
    .EXAMPLE
        RemoveZoneIdentifier
    .EXAMPLE
        RemoveZoneIdentifier -Path 'C:\Dev\_Config\Scripts' -WhatIf
    #>
    [CmdletBinding(SupportsShouldProcess)]
    [OutputType([bool])]
    param(
        [Parameter(Position = 0)]
        [string]$Path = (Get-Location).ProviderPath
    )

    if (-not (Test-Path -LiteralPath $Path -PathType Container)) {
        LogError "Folder not found: $Path"
        return $false
    }

    $streamName = 'Zone.Identifier'
    $scanned = 0
    $removed = 0
    $failed  = 0

    LogInfo "Scanning for $streamName streams under: $Path"
    $files = Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue

    foreach ($file in $files) {
        $scanned++

        # Check before changing: only act on files that actually carry the stream
        $stream = Get-Item -LiteralPath $file.FullName -Stream $streamName -ErrorAction SilentlyContinue
        if (-not $stream) { continue }

        if (-not $PSCmdlet.ShouldProcess($file.FullName, "Remove $streamName stream")) { continue }

        try {
            Remove-Item -LiteralPath $file.FullName -Stream $streamName -Force -ErrorAction Stop
            $removed++
            LogInfo "Unblocked: $($file.FullName)"
        }
        catch {
            $failed++
            LogException "Failed to remove $streamName from $($file.FullName)" -ErrorRecord $_
        }
    }

    LogInfo "Files scanned: $scanned  Unblocked: $removed  Failed: $failed"

    if ($failed -gt 0) {
        LogWarning "$failed file(s) could not be unblocked."
        return $false
    }
    return $true
}

function EnsureDirectory {
    <# Create a directory if it does not exist. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)]
        [string]$Path
    )

    if (Test-Path -LiteralPath $Path -PathType Container) {
        LogInfo "Directory already exists, skipping: $Path"
        return
    }

    try {
        [void][IO.Directory]::CreateDirectory($Path)
        LogInfo "Created directory: $Path"
    }
    catch {
        LogError "Failed to create directory '$Path': $($_.Exception.Message)"
        throw
    }
}

function EnsureSymbolicLink {
    <#
    .SYNOPSIS
        DEPRECATED. Use Set-RedirectPath. Kept so older scripts keep working.
    .DESCRIPTION
        Links LinkPath to an existing TargetPath. A real file or folder at LinkPath is
        backed up first. A link to the wrong place now fails instead of being replaced.
        Folders get a junction (no elevation needed), files get a symbolic link.
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$LinkPath,
        [Parameter(Mandatory)][string]$TargetPath
    )

    if (-not (Test-Path -LiteralPath $TargetPath)) {
        LogError "Link target does not exist, cannot link: $TargetPath"
        throw "Missing target: $TargetPath"
    }

    $linkType = if (Test-Path -LiteralPath $TargetPath -PathType Container) { 'Junction' } else { 'SymbolicLink' }

    Set-RedirectPath -Source $LinkPath -Destination $TargetPath -LinkType $linkType `
        -BackupSource -PassThru -ErrorAction Stop
}

function SetUserEnvVarIfChanged {
    <# Set a persistent User environment variable (and the current process) only if it changed. #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][string]$Name,
        [Parameter(Mandatory)][string]$Value
    )

    $current = [Environment]::GetEnvironmentVariable($Name, 'User')
    if ($current -eq $Value) {
        LogInfo "Env var '$Name' already set correctly, skipping."
        return
    }

    [Environment]::SetEnvironmentVariable($Name, $Value, 'User')
    [Environment]::SetEnvironmentVariable($Name, $Value, 'Process')
    LogInfo "Set user env var: $Name"
}

function Test-CommandAvailable {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)][string]$Name
    )

    [bool](Get-Command -Name $Name -ErrorAction SilentlyContinue)
}

function Invoke-NativeCommand {
    <#
    .SYNOPSIS
        Run an external program, show its output, and log its exit code.
    .PARAMETER PassThru
        Return the exit code (otherwise nothing is returned).
    .EXAMPLE
        $code = Invoke-NativeCommand { git status } -PassThru
    #>
    [CmdletBinding()]
    param(
        [Parameter(Mandatory)][scriptblock]$Command,
        [switch]$PassThru
    )

    $previous = $ErrorActionPreference
    $ErrorActionPreference = 'Continue'
    $global:LASTEXITCODE = 0
    $commandText = "$Command".Trim()

    try {
        LogInfo "Executing: $commandText"
        & $Command 2>&1 | Out-Default
        $code = $global:LASTEXITCODE
    }
    finally {
        $ErrorActionPreference = $previous
    }

    if ($code -ne 0) { LogWarning "Command exited with code ${code}: $commandText" }
    else             { LogInfo "Finished: $commandText" }

    if ($PassThru) { $code }
}

# Replaces the built-in pause. Does nothing when there is no interactive console.
function Pause {
    param([string]$Message = 'Press any key to continue...')

    if ($psISE) {
        Add-Type -AssemblyName System.Windows.Forms
        [void][System.Windows.Forms.MessageBox]::Show($Message)
    }
    elseif ($Host.Name -eq 'ConsoleHost' -and [Environment]::UserInteractive) {
        Write-Host $Message -ForegroundColor Yellow
        [void]$Host.UI.RawUI.ReadKey('NoEcho,IncludeKeyDown')
    }
}
function Repair-CsLibComponentZoneIdentifier {
    <# Check and remove Mark-of-the-Web only after a component load is blocked by security policy.
       Returns $true only when the Zone.Identifier stream was actually removed. #>
    [CmdletBinding()]
    [OutputType([bool])]
    param([Parameter(Mandatory)][string]$Path)

    try {
        $stream = Get-Item -LiteralPath $Path -Stream 'Zone.Identifier' -ErrorAction SilentlyContinue
        if (-not $stream) { return $false }
        LogWarning "Security load failure; removing Zone.Identifier from trusted library component: $Path"
        Remove-Item -LiteralPath $Path -Stream 'Zone.Identifier' -Force -ErrorAction Stop
        return $true
    }
    catch {
        LogException "Unable to remove Zone.Identifier: $Path" -ErrorRecord $_ -Show
        return $false
    }
}
#endregion Helper functions

#region Library initialisation
#-------------------------------------------------------------------------------
Initialize-CsLog

LogInfo '--------------------------------------------------------------------------'
LogInfo "CsLib.All-Modules.ps1 v$CsLibVersion initialising..."

foreach ($CsLibComponent in $CsLibComponents) {

    $CsLibComponentPath = Join-Path -Path $LibraryPath -ChildPath $CsLibComponent

    if (-not (Test-Path -LiteralPath $CsLibComponentPath)) {
        LogError "Library component is missing: $CsLibComponentPath"
        throw "Library component '$CsLibComponentPath' is missing. Check the contents of $LibraryPath."
    }

    LogInfo "Loading $CsLibComponentPath"
    $CsLibAttempt = 0
    while ($true) {
        $CsLibAttempt++
        $CsLibSavedErrorAction = $ErrorActionPreference
        try {
            # Dot-source here, not inside a function, to preserve the caller's scope.
            $ErrorActionPreference = 'Stop'
            . $CsLibComponentPath
            break
        }
        catch {
            $CsLibLoadError = $_
            $CsLibSecurityFailure = ($_.Exception -is [System.Management.Automation.PSSecurityException]) -or
                ($_.FullyQualifiedErrorId -match 'UnauthorizedAccess|PSSecurityException')
            if ($CsLibAttempt -eq 1 -and $CsLibSecurityFailure -and
                (Repair-CsLibComponentZoneIdentifier -Path $CsLibComponentPath)) {
                LogInfo "Retrying library component once: $CsLibComponentPath"
                continue
            }
            LogException "Cannot load library component: $CsLibComponentPath" -ErrorRecord $CsLibLoadError -Show
            throw
        }
        finally {
            $ErrorActionPreference = $CsLibSavedErrorAction
        }
    }
}

Remove-Variable -Name 'CsLibComponents', 'CsLibComponent', 'CsLibComponentPath', 'CsLibAttempt', 'CsLibSavedErrorAction', 'CsLibLoadError', 'CsLibSecurityFailure' -ErrorAction SilentlyContinue

if ( $errorCount -ne 0 -or $exitCode -ne 0 -or $setDisplayLogOnExit ) {
    LogWarning "Errors or warnings occurred during initialization."
}
else {
    LogInfo "CsLib.All-Modules.ps1 v$CsLibVersion loaded successfully"
}
LogInfo '--------------------------------------------------------------------------'
#endregion Library initialisation

#-------------------------------------------------------------------------------
# End of Script Library
#-------------------------------------------------------------------------------
