#Requires -Version 5.1
<#
.SYNOPSIS
    Generate the CsLib default settings file and update the Shared, Local and
    per-computer settings files under _Private.

.DESCRIPTION
    - Regenerates _Config\Scripts\_Templates\CsLib.Settings.Default.psd1
    - Settings files (all under $CsDev_Private):
        _Shared\CsLib.Settings.Shared.psd1
        _Local\CsLib.Settings.Local.psd1
        <COMPUTERNAME>\CsLib.Settings.psd1
      Only an existing Shared file gets missing keys added with default values.
      Local and computer files are never changed: they hold overrides only.
      Missing files are NOT created: copy from the *.template.psd1 written beside
      each (keys are commented out in the Local and computer templates).
    - Get-CsLibSettings loads Shared, Local, then computer. Later files override.
    - Dot-source to use the functions without running setup.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\CsLib.Settings.Create.ps1
    .\CsLib.Settings.Create.ps1 -WhatIf

    . .\CsLib.Settings.Create.ps1
    $settings = Get-CsLibSettings

.NOTES
    Version:        1.2.0
    Author:         CShawky
    Created:        2026-10-10
    Last Modified:  2026-12-27
    Changes:        1.2.0 Standard header and include 1.2.0. Uses $CsDev_* paths;
                          settings live under _Private. Dot-sourcing no longer runs setup.
                          Defaults are added to Shared only.
    Test script:    None yet
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Quiet
)

if ($Quiet) {
    $PSDefaultParameterValues = @{ 'LogInfo:Quiet' = $true }
    $ProgressPreference = 'SilentlyContinue'
}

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

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$DefaultSettingsFile = Join-Path $CsDev_Scripts '_Templates\CsLib.Settings.Default.psd1'
$SettingsFiles = @(    # Load order: later files override earlier ones
    Join-Path $CsDev_Private '_Shared\CsLib.Settings.Shared.psd1'
    Join-Path $CsDev_Private '_Local\CsLib.Settings.Local.psd1'
    Join-Path $CsDev_Private "$env:COMPUTERNAME\CsLib.Settings.psd1"
)

#-------------------------------------------------------------------------------
# Functions
#-------------------------------------------------------------------------------
function Get-CsLibDefaultSettings {
    # Secrets are placeholders so the default file never contains real keys
    @{
        ColiAppKey          = 'ColiAppKey'
        OmniRouterUrl       = 'http://localhost:20128'
        OmniRouterKey       = 'OmniRouterKey'
        OmniRouterAdminKey  = 'NotSet'
        DevBasePath         = $CsDev_Base
        DevModelPath        = $CsDev_Models1
        DevModelMirrorPath1 = ''
        DevModelMirrorPath2 = ''
        DevModelMirrorPath3 = ''
    }
}

function ConvertTo-PsdLiteral {
    param($Value)
    if ($Value -is [bool]) {
        if ($Value) { return '$true' } else { return '$false' }
    }
    if ($Value -is [int] -or $Value -is [long] -or $Value -is [double]) { return [string]$Value }
    return "'" + ([string]$Value).Replace("'", "''") + "'"
}

function Write-SettingsFile {
    # Write a hashtable to a .psd1 file, keys sorted. Honours -WhatIf.
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][hashtable]$Settings,
        [switch]$CommentedOut
    )

    if ($WhatIfPreference) { LogInfo "WhatIf: would write $Path"; return }

    EnsureDirectory -Path (Split-Path -Path $Path -Parent)
    $lines = foreach ($key in ($Settings.Keys | Sort-Object)) {
        $prefix = if ($CommentedOut) { '    # ' } else { '    ' }
        "$prefix$key = " + (ConvertTo-PsdLiteral $Settings[$key])
    }
    Set-Content -LiteralPath $Path -Value ("@{`r`n" + ($lines -join "`r`n") + "`r`n}") -Encoding UTF8
    LogInfo "Wrote: $Path"
}

function Update-CsLibSettingsFile {
    # Add missing keys to an existing settings file. Existing and extra keys are kept.
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][hashtable]$Defaults
    )

    if (-not (Test-Path -LiteralPath $Path)) {
        LogWarning "Settings file does not exist (copy from its template): $Path"
        return
    }
    try {
        $current = Import-PowerShellDataFile -LiteralPath $Path
    }
    catch {
        LogError "Could not parse settings file; left unchanged: $Path"
        throw
    }

    $added = @($Defaults.Keys | Where-Object { -not $current.ContainsKey($_) })
    if (-not $added.Count) { LogInfo "Up to date: $Path"; return }

    foreach ($key in $added) { $current[$key] = $Defaults[$key] }
    Write-SettingsFile -Path $Path -Settings $current
    LogInfo "Added to ${Path}: $($added -join ', ')"
}

function Invoke-CsLibSettingsSetup {
    $defaults = Get-CsLibDefaultSettings
    Write-SettingsFile -Path $DefaultSettingsFile -Settings $defaults

    # Defaults go to Shared only, so they never mask Shared values from a later file
    Update-CsLibSettingsFile -Path $SettingsFiles[0] -Defaults $defaults

    for ($i = 0; $i -lt $SettingsFiles.Count; $i++) {
        $template = $SettingsFiles[$i] -replace '\.psd1$', '.template.psd1'
        Write-SettingsFile -Path $template -Settings $defaults -CommentedOut:($i -gt 0)
    }
}

function Get-CsLibSettings {
    [CmdletBinding()]
    param()

    $result = @{}
    foreach ($path in $SettingsFiles) {
        if (-not (Test-Path -LiteralPath $path)) { Write-Verbose "Skipped: $path"; continue }
        $data = Import-PowerShellDataFile -LiteralPath $path
        foreach ($key in $data.Keys) { $result[$key] = $data[$key] }
        Write-Verbose "Loaded: $path"
    }
    [pscustomobject]$result
}

#-------------------------------------------------------------------------------
# Main Script Logic. Skipped when the script is dot-sourced.
#-------------------------------------------------------------------------------
if ($MyInvocation.InvocationName -eq '.') { return }

$scriptName = Split-Path -Path $PSCommandPath -Leaf
$exitCode = 0
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan
    if (-not (Test-Path -LiteralPath $CsDev_Private)) { throw "Private folder not found: $CsDev_Private" }

    Invoke-CsLibSettingsSetup

    LogInfo "=== Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode"
    exit $exitCode
}

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
