<#
.SYNOPSIS
    Disable Shared Computer Activation (SCA) for Click-to-Run Office on a single-user PC.

.DESCRIPTION
    Clears the following activation failure:

        Account Issue
        The products we found in your account cannot be used to activate Office
        in shared computer scenarios.
        Error Code: 0x80004005

    Root cause: HKLM\SOFTWARE\Microsoft\Office\ClickToRun\Configuration holds
    SharedComputerLicensing = 1, but the assigned product has no shared-computer-
    activation right (Microsoft 365 Personal/Family, retail perpetual Office).

    Steps performed:
        1. Stop Office apps if they are running (only with -Force).
        2. Set SharedComputerLicensing to 0.
        3. Run a Click-to-Run Quick Repair matching the installed bitness.
        4. Clear cached activation tokens.
        5. Verify the registry value and report the next manual step.

    Requires administrator rights; the script relaunches itself elevated (UAC).

.PARAMETER Quiet
    Suppress non-error console output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done without making any changes or prompting for UAC.

.PARAMETER Force
    Stop running Office apps without asking. Without it the script aborts.

.PARAMETER SkipRepair
    Only change the registry value; do not run the Quick Repair.

.EXAMPLE
    .\Fix-OfficeSharedComputerLicensing.ps1
    .\Fix-OfficeSharedComputerLicensing.ps1 -Force
    .\Fix-OfficeSharedComputerLicensing.ps1 -WhatIf
    .\Fix-OfficeSharedComputerLicensing.ps1 -SkipRepair

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        2026-11-08
    Last Modified:  2026-11-08
    Changes:        2.0.0 Rewritten on PowershellTemplate.ps1. Logging, elevation and
                          process handling now come from the CsLib libraries instead of
                          local copies. Added -WhatIf and -SkipRepair.
                    1.0.0 Initial version.

#>

[CmdletBinding()]
param(
    [switch]$Quiet,
    [switch]$WhatIf,
    [switch]$Force,
    [switch]$SkipRepair
)

#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.0.4
    $includePaths = @(
        (Join-Path $PSScriptRoot "~Include\CsLib.All-Modules.ps1"),
        (Join-Path $PSScriptRoot "..\~Include\CsLib.All-Modules.ps1"),
        (Join-Path $PSScriptRoot "..\..\~Include\CsLib.All-Modules.ps1"),
        (Join-Path $PSScriptRoot "..\~Config\Scripts\~Include\CsLib.All-Modules.ps1")
    )
    $includeLoaded = $false
    foreach ($includePath in $includePaths) {
        if (Test-Path -LiteralPath $includePath) {
            . $includePath
            LogInfo "Loaded: $includePath" -ForegroundColor Green
            $includeLoaded = $true
            break
        }
    }
    if (-not $includeLoaded) {
        Write-Error "CsLib.All-Modules.ps1 not found. Searched:`n$($includePaths -join "`n")"
        exit 1
    }
    LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
# $MainScript / $MainScriptName / $logfile come from CsLib.All-Modules.ps1.

$exitCode = 0

# Suppress output if -Quiet flag set
if ($Quiet) {
    $ProgressPreference = 'SilentlyContinue'
}

$configKey       = 'HKLM:\SOFTWARE\Microsoft\Office\ClickToRun\Configuration'
$clickToRunExe   = @(
    'C:\Program Files\Common Files\Microsoft Shared\ClickToRun\OfficeClickToRun.exe'
    'C:\Program Files (x86)\Common Files\Microsoft Shared\ClickToRun\OfficeClickToRun.exe'
)
$officeRoots     = @(
    'C:\Program Files\Microsoft Office\root\Office16'
    'C:\Program Files (x86)\Microsoft Office\root\Office16'
)
$tokenCache      = Join-Path $env:LOCALAPPDATA 'Microsoft\Office\Licenses'

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogInfo '=== Pre-flight Checks ===' -ForegroundColor Cyan -Quiet:$Quiet

if ($WhatIf) {
    LogInfo '[WhatIf] Elevation skipped; no changes will be made.' -Quiet:$Quiet
}
else {
    # Machine-scope change: relaunch elevated and exit with the elevated result.
    RunAsAdmin -NoKeepOpen
}

if (-not (Test-Path -LiteralPath $configKey)) {
    LogError "Click-to-Run configuration not found: $configKey"
    exit 2
}

$c2rPath = $clickToRunExe | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
if (-not $c2rPath) {
    LogError 'OfficeClickToRun.exe not found; is Click-to-Run Office installed?'
    exit 2
}

$config       = Get-ItemProperty -Path $configKey
$platform     = $config.Platform
$releaseIds   = $config.ProductReleaseIds
$c2rVersion   = $config.VersionToReport

if (-not $platform) {
    $platform = if (Test-Path -LiteralPath 'C:\Program Files\Microsoft Office\root\Office16\WINWORD.EXE') { 'x64' } else { 'x86' }
    LogWarning "Platform missing from $configKey; inferred '$platform'." -Quiet:$Quiet
}

LogInfo "Installed products : $releaseIds" -Quiet:$Quiet
LogInfo "Office version     : $c2rVersion   platform: $platform" -Quiet:$Quiet
LogInfo "Config key         : $configKey" -Quiet:$Quiet

LogInfo 'Pre-flight checks passed.' -ForegroundColor Green -Quiet:$Quiet

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $MainScriptName ===" -ForegroundColor Cyan -Quiet:$Quiet

    # -------------------------------------------------------------------------
    # 1. Make sure no Office app is using the licensing stack
    # -------------------------------------------------------------------------
    $activeRoots = @($officeRoots | Where-Object { Test-Path -LiteralPath $_ })

    if ($activeRoots.Count) {
        $running = @(Get-CsProcessByExecutableRoot -PathRoot $activeRoots -Quiet:$Quiet)

        if ($running.Count) {
            Write-CsProcessList -Process $running -Quiet:$Quiet

            if (-not $Force) {
                LogError 'Office apps are running. Close them or rerun with -Force.'
                exit 3
            }

            if ($WhatIf) {
                LogInfo "[WhatIf] Would stop $($running.Count) Office process(es)." -Quiet:$Quiet
            }
            else {
                Stop-CsProcessList -Process $running -TimeoutSeconds 20 -Quiet:$Quiet
            }
        }
        else {
            LogInfo 'PASS  No Office apps are running' -ForegroundColor Green -Quiet:$Quiet
        }
    }

    # -------------------------------------------------------------------------
    # 2. Disable Shared Computer Activation
    # -------------------------------------------------------------------------
    $current = $config.SharedComputerLicensing
    LogInfo "Current SharedComputerLicensing = $current" -Quiet:$Quiet

    if ($current -eq 0) {
        LogInfo 'PASS  Shared Computer Activation is already disabled' -ForegroundColor Green -Quiet:$Quiet
    }
    elseif ($WhatIf) {
        LogInfo '[WhatIf] Would set SharedComputerLicensing = 0' -Quiet:$Quiet
    }
    else {
        Set-ItemProperty -Path $configKey -Name SharedComputerLicensing -Value 0 -Type DWord

        $verified = (Get-ItemProperty -Path $configKey -Name SharedComputerLicensing).SharedComputerLicensing
        if ($verified -ne 0) {
            LogError "Registry value did not stick (value is $verified)."
            exit 4
        }

        LogInfo 'PASS  SharedComputerLicensing set to 0' -ForegroundColor Green -Quiet:$Quiet
    }

    # -------------------------------------------------------------------------
    # 3. Quick Repair so licensing re-provisions in per-user mode
    # -------------------------------------------------------------------------
    if ($SkipRepair) {
        LogInfo 'Skipping Quick Repair (-SkipRepair).' -Quiet:$Quiet
    }
    elseif ($WhatIf) {
        LogInfo "[WhatIf] Would run: `"$c2rPath`" scenario=Repair platform=$platform culture=en-us RepairType=QuickRepair" -Quiet:$Quiet
    }
    else {
        $repairCode = Invoke-NativeCommand -PassThru -Command {
            & $c2rPath scenario=Repair "platform=$platform" culture=en-us RepairType=QuickRepair
        }

        if ($repairCode -ne 0) {
            LogError "Quick Repair failed with exit code $repairCode."
            exit 5
        }

        LogInfo 'PASS  Quick Repair completed' -ForegroundColor Green -Quiet:$Quiet
    }

    # -------------------------------------------------------------------------
    # 4. Clear cached activation tokens (only when this run changed the mode,
    #    so a repeated run does not force a fresh sign-in for no reason)
    # -------------------------------------------------------------------------
    $modeChanged = ($current -ne 0)

    if (-not $modeChanged) {
        LogInfo 'PASS  Activation tokens left in place (mode unchanged)' -ForegroundColor Green -Quiet:$Quiet
    }
    elseif (Test-Path -LiteralPath $tokenCache) {
        if ($WhatIf) {
            LogInfo "[WhatIf] Would clear cached activation tokens: $tokenCache" -Quiet:$Quiet
        }
        else {
            Get-ChildItem -LiteralPath $tokenCache -Force -ErrorAction SilentlyContinue |
                Remove-Item -Recurse -Force -ErrorAction SilentlyContinue
            LogInfo "PASS  Cleared cached activation tokens: $tokenCache" -ForegroundColor Green -Quiet:$Quiet
        }
    }
    else {
        LogInfo 'PASS  No cached activation tokens to clear' -ForegroundColor Green -Quiet:$Quiet
    }

    # -------------------------------------------------------------------------
    # 5. Verify
    # -------------------------------------------------------------------------
    $final = (Get-ItemProperty -Path $configKey -Name SharedComputerLicensing).SharedComputerLicensing
    $service = Get-Service -Name ClickToRunSvc -ErrorAction SilentlyContinue
    $serviceState = if ($service) { $service.Status } else { 'missing' }

    if ($final -eq 0) {
        LogInfo "PASS  SharedComputerLicensing = $final; ClickToRunSvc = $serviceState" -ForegroundColor Green -Quiet:$Quiet
    }
    else {
        LogError "SharedComputerLicensing = $final; expected 0."
        $exitCode = 4
    }

    if ($WhatIf) {
        LogInfo '[WhatIf] No changes were made.' -Quiet:$Quiet
    }
    else {
        LogInfo 'Next: open Word or Excel, sign in with the subscription account, then check File > Account.' -ForegroundColor Cyan -Quiet:$Quiet
        LogInfo 'Note: shared computer activation needs M365 Apps for enterprise or Business Premium; Personal/Family is per-user only.' -Quiet:$Quiet
    }

    LogInfo '=== Script Completed Successfully ===' -ForegroundColor Green -Quiet:$Quiet
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode" -ForegroundColor Yellow -Quiet:$Quiet
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
