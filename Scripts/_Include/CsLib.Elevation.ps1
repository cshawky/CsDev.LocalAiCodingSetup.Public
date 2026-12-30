#Requires -Version 5.1
<#
.SYNOPSIS
    Relaunch a script elevated (UAC prompt) when it needs administrator rights.

.DESCRIPTION
    A running process cannot raise its own privileges. Start-ElevatedScript starts a new
    elevated PowerShell that runs the same script with the same parameters, waits for it,
    and returns its exit code. The calling (non-elevated) script should then exit with
    that code.

    Public functions:
        RunAsAdmin              One-line guard: continue if elevated, otherwise relaunch
                                the calling script elevated and exit with its exit code.
        Start-ElevatedScript    Relaunch a script elevated and return its exit code.

    Private helpers (usable for tests):
        ConvertTo-CsPsLiteral   Value -> PowerShell literal text.
        ConvertTo-CsArgumentText  Bound parameters -> "-Name value" text.

    Notes:
        * The elevated run is a separate window. Log* output still goes to the same log
          file (the elevated run appends instead of resetting it). Use -KeepOpen so the
          window stays until you press Enter.
        * Interactive prompts (e.g. Install/Skip/Abort) appear in the elevated window.
        * Forwarded parameters: switches, booleans, numbers, strings and arrays of those.
          Hashtables and script blocks are not supported and throw.
        * Elevated sessions do not see mapped network drives of the normal session.
        * Needs an interactive desktop (UAC). Declined UAC returns 1223.

.EXAMPLE
    # Directly after the library include block of a script that needs elevation:
    RunAsAdmin

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-11-07
    Last Modified:  2026-11-07
    Changes:        1.1.0 Added RunAsAdmin.
                    1.0.0 Initial version
#>

#region Dependencies
#-------------------------------------------------------------------------------
# Logging and Test-IsAdmin come from CsLib.All-Modules.ps1, which normally loads this
# file. When this file is run on its own, load that library and stop (same pattern as
# CsLib.App-Install.ps1).
#-------------------------------------------------------------------------------
if (-not (Get-Command -Name 'LogInfo' -ErrorAction SilentlyContinue)) {
    $ElevationMasterLib = Join-Path -Path $PSScriptRoot -ChildPath 'CsLib.All-Modules.ps1'

    if (-not (Test-Path -LiteralPath $ElevationMasterLib)) {
        throw "CsLib.Elevation.ps1 needs CsLib.All-Modules.ps1 in '$PSScriptRoot'."
    }

    . $ElevationMasterLib

    Remove-Variable -Name 'ElevationMasterLib' -ErrorAction SilentlyContinue
    return
}
#endregion Dependencies


#region Helpers
#-------------------------------------------------------------------------------

function ConvertTo-CsPsLiteral {
    <# Convert a value to text that PowerShell parses back to the same value. #>

    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [AllowNull()]
        [AllowEmptyString()]
        $Value
    )

    if ($null -eq $Value) {
        return '$null'
    }

    if ($Value -is [System.Collections.IDictionary] -or $Value -is [scriptblock]) {
        throw "Cannot forward a $($Value.GetType().Name) to an elevated session."
    }

    if ($Value -is [bool]) {
        if ($Value) { return '$true' } else { return '$false' }
    }

    if ($Value -is [int] -or $Value -is [long] -or $Value -is [double] -or $Value -is [decimal]) {
        return [string]::Format([Globalization.CultureInfo]::InvariantCulture, '{0}', $Value)
    }

    if ($Value -is [System.Collections.IEnumerable] -and $Value -isnot [string]) {
        $items = @($Value | ForEach-Object { ConvertTo-CsPsLiteral $_ })

        if ($items.Count -eq 0) {
            return '@()'
        }

        return ($items -join ',')
    }

    # PowerShell treats the curly single quotes as quotes too, so double them as well.
    $text = [regex]::Replace([string]$Value, "(['\u2018\u2019\u201A\u201B])", '$1$1')

    "'" + $text + "'"
}


function ConvertTo-CsArgumentText {
    <# Convert bound parameters to "-Name value" text for a script call. #>

    [CmdletBinding()]
    [OutputType([string])]
    param(
        [System.Collections.IDictionary]$BoundParameters = @{}
    )

    $parts = foreach ($name in ($BoundParameters.Keys | Sort-Object)) {

        if ($name -notmatch '^[A-Za-z_][A-Za-z0-9_]*$') {
            throw "Invalid parameter name: '$name'"
        }

        $value = $BoundParameters[$name]

        if ($value -is [switch]) {
            if ($value.IsPresent) { "-$name" } else { "-${name}:`$false" }
        }
        elseif ($value -is [bool]) {
            "-${name}:$(ConvertTo-CsPsLiteral $value)"
        }
        elseif ($null -ne $value) {
            "-$name $(ConvertTo-CsPsLiteral $value)"
        }
    }

    @($parts) -join ' '
}

#endregion Helpers


#region Public functions
#-------------------------------------------------------------------------------

function Start-ElevatedScript {
    <#
    .SYNOPSIS
        Run a script again in an elevated PowerShell (UAC prompt) and return its exit code.

    .PARAMETER ScriptPath
        Script to run. Pass $PSCommandPath.

    .PARAMETER BoundParameters
        Parameters to forward. Pass $PSBoundParameters.

    .PARAMETER KeepOpen
        Keep the elevated window open until Enter is pressed, so its output can be read.

    .OUTPUTS
        Exit code of the elevated run. 1223 means the UAC prompt was declined; 1 means
        the elevated run could not be started.
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([int])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$ScriptPath,

        [Parameter(Position = 1)]
        [System.Collections.IDictionary]$BoundParameters = @{},

        [switch]$KeepOpen
    )

    if (Test-IsAdmin) {
        throw 'Already elevated: Start-ElevatedScript is for non-elevated sessions only. Check Test-IsAdmin first.'
    }

    if (-not (Test-Path -LiteralPath $ScriptPath -PathType Leaf)) {
        LogError "Cannot elevate, script not found: $ScriptPath"
        return 1
    }

    if (-not [Environment]::UserInteractive) {
        LogError 'Cannot elevate: no interactive desktop for the UAC prompt.'
        return 1
    }

    $argumentText = ConvertTo-CsArgumentText -BoundParameters $BoundParameters

    # Same host as the current one (pwsh or powershell); the ISE is not a valid target.
    $hostExe = (Get-Process -Id $PID).Path
    if (-not $hostExe -or [IO.Path]::GetFileName($hostExe) -notmatch '^(pwsh|powershell)\.exe$') {
        $hostExe = Join-Path -Path $PSHOME -ChildPath 'powershell.exe'
    }

    # $LogAppend keeps the log from the non-elevated run. LASTEXITCODE is cleared so a
    # native command inside the script cannot leak its code as the script's result.
    $lines = [System.Collections.Generic.List[string]]::new()
    $lines.Add("Set-Location -LiteralPath $(ConvertTo-CsPsLiteral (Get-Location).ProviderPath)")
    $lines.Add('$LogAppend = $true')
    $lines.Add('$global:LASTEXITCODE = $null')
    $lines.Add('try {')
    $lines.Add("    & $(ConvertTo-CsPsLiteral $ScriptPath) $argumentText")
    $lines.Add('    $code = $LASTEXITCODE')
    $lines.Add('}')
    $lines.Add('catch {')
    $lines.Add('    Write-Host $_ -ForegroundColor Red')
    $lines.Add('    $code = 1')
    $lines.Add('}')
    $lines.Add('if ($null -eq $code) { $code = 0 }')

    if ($KeepOpen) {
        $lines.Add("Write-Host ''")
        $lines.Add("Write-Host 'Finished (exit code ' `$code '). Press Enter to close.'")
        $lines.Add('[void](Read-Host)')
    }

    $lines.Add('exit $code')

    $encoded = [Convert]::ToBase64String([Text.Encoding]::Unicode.GetBytes($lines -join "`n"))

    $launchArgs = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-EncodedCommand', $encoded)

    if (-not $PSCmdlet.ShouldProcess($ScriptPath, 'Relaunch elevated (UAC prompt)')) {
        return 0
    }

    LogInfo "Relaunching elevated: $ScriptPath $argumentText" -ForegroundColor Yellow

    try {
        $process = Start-Process -FilePath $hostExe -ArgumentList $launchArgs -Verb RunAs -Wait -PassThru -ErrorAction Stop
    }
    catch {
        $ex = $_.Exception

        $declined = ($ex.NativeErrorCode -eq 1223) -or
                    ($ex.InnerException -and $ex.InnerException.NativeErrorCode -eq 1223) -or
                    ($ex.Message -match 'canceled by the user')

        if ($declined) {
            LogError 'Elevation was declined at the UAC prompt.'
            return 1223
        }

        LogException 'Elevated launch failed' -ErrorRecord $_ -Show
        return 1
    }

    $code = if ($process -and $null -ne $process.ExitCode) { [int]$process.ExitCode } else { 0 }

    LogInfo "Elevated run finished with exit code $code"

    $code
}


function RunAsAdmin {
    <#
    .SYNOPSIS
        Make sure the calling script runs elevated. Call it once, near the top.

    .DESCRIPTION
        Already elevated: returns and the script carries on.
        Not elevated: relaunches the calling script (same parameters) elevated, waits, and
        EXITS the calling script with the elevated run's exit code. Unlike the other
        library functions this one deliberately calls exit.

        Must be called from a script file; from a console prompt it throws (it will not
        close your session). Returns nothing.

    .PARAMETER NoKeepOpen
        Do not hold the elevated window open at the end (default is to wait for Enter).
    #>

    [CmdletBinding()]
    param(
        [switch]$NoKeepOpen
    )

    if (Test-IsAdmin) {
        return
    }

    # Inside a function, $PSCommandPath is this library: use the caller's values instead.
    $callerScript = $MyInvocation.PSCommandPath

    if (-not $callerScript) {
        throw 'RunAsAdmin must be called from a script file.'
    }

    $callerParams = Get-Variable -Name 'PSBoundParameters' -Scope 1 -ValueOnly -ErrorAction SilentlyContinue

    if ($null -eq $callerParams) {
        $callerParams = @{}
    }

    LogWarning 'Administrator rights are required. Relaunching elevated (UAC prompt)...'

    $code = Start-ElevatedScript -ScriptPath $callerScript -BoundParameters $callerParams -KeepOpen:(-not $NoKeepOpen)

    exit $code
}

#endregion Public functions


#-------------------------------------------------------------------------------
# Library initialisation
#-------------------------------------------------------------------------------

LogInfo 'CsLib.Elevation.ps1 loaded successfully'

#-------------------------------------------------------------------------------
# End of Script Library
#-------------------------------------------------------------------------------
