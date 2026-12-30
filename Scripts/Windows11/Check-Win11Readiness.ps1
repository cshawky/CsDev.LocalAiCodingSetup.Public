<#
.SYNOPSIS
    Read-only Windows 10 to Windows 11 upgrade readiness checks.

.DESCRIPTION
    Checks OS build, UEFI/Secure Boot, TPM 2.0, GPT, CPU, RAM, free space, BitLocker,
    activation, domain secure channel and pending reboot.
    Makes no changes. Requires administrator.
    Exit code: 0 = no FAIL results, 1 = at least one FAIL.

.PARAMETER MinFreeGB
    Minimum free space on C: in GB. Default 25.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.EXAMPLE
    .\Check-Win11Readiness.ps1
    .\Check-Win11Readiness.ps1 -Quiet

.NOTES
    Version:        1.1.0
    Author:         CShawky
    Created:        2026-11-08
    Last Modified:  2026-11-08
    Changes:        1.1.0 Aligned to PowershellTemplate. 1.0.0 Initial version
#>

[CmdletBinding()]
param(
    [int]$MinFreeGB = 25,
    [switch]$Quiet
)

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
# Elevation: machine-scope installs need administrator rights.
# Relaunch this script elevated (UAC prompt) and exit with its result.
#-------------------------------------------------------------------------------
RunAsAdmin   # Machine-scope installs need elevation; relaunches this script elevated if needed

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
if (-not (Test-IsAdmin)) {
    LogError 'This script requires administrator privileges.'
    exit 1
}


#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
$exitCode = 0
$script:Results = [System.Collections.Generic.List[object]]::new()

function Add-Result {
    param([string]$Check, [ValidateSet('PASS', 'WARN', 'FAIL')][string]$Status, [string]$Detail)
    $script:Results.Add([pscustomobject]@{ Check = $Check; Status = $Status; Detail = $Detail })
    $line = "$Status  $Check - $Detail"
    switch ($Status) {
        'PASS' { LogInfo $line -ForegroundColor Green -Quiet:$Quiet }
        'WARN' { LogWarning $line }
        'FAIL' { LogError $line }
    }
}

try {
    LogInfo "=== Win11 readiness: $env:COMPUTERNAME ===" -ForegroundColor Cyan -Quiet:$Quiet

    # OS build
    $os = Get-CimInstance Win32_OperatingSystem
    $cv = Get-ItemProperty 'HKLM:\SOFTWARE\Microsoft\Windows NT\CurrentVersion'
    $build = [int]$os.BuildNumber
    if ($build -ge 22000)             { Add-Result 'OS' 'WARN' "Already Win 11 (build $build)" }
    elseif ($cv.DisplayVersion -eq '22H2') { Add-Result 'OS' 'PASS' "$($os.Caption) 22H2 ($build)" }
    else                              { Add-Result 'OS' 'FAIL' "$($os.Caption) $($cv.DisplayVersion) ($build) - update to 22H2 first" }
    Add-Result 'Edition' 'PASS' $cv.EditionID

    # UEFI + Secure Boot
    try {
        if (Confirm-SecureBootUEFI -ErrorAction Stop) { Add-Result 'SecureBoot' 'PASS' 'UEFI, enabled' }
        else { Add-Result 'SecureBoot' 'FAIL' 'UEFI, Secure Boot disabled' }
    }
    catch { Add-Result 'SecureBoot' 'FAIL' 'Legacy BIOS or unsupported' }

    # TPM 2.0
    $tpm = Get-Tpm
    $tpmWmi = Get-CimInstance -Namespace 'root\cimv2\Security\MicrosoftTpm' -ClassName Win32_Tpm -ErrorAction SilentlyContinue
    $spec = if ($tpmWmi) { $tpmWmi.SpecVersion } else { 'n/a' }
    if ($tpm.TpmPresent -and $tpm.TpmReady -and $spec -like '2.0*') { Add-Result 'TPM' 'PASS' "Ready, spec $spec" }
    else { Add-Result 'TPM' 'FAIL' "Present=$($tpm.TpmPresent) Ready=$($tpm.TpmReady) Spec=$spec" }

    # GPT
    $disk = Get-Disk -Number (Get-Partition -DriveLetter C).DiskNumber
    if ($disk.PartitionStyle -eq 'GPT') { Add-Result 'DiskStyle' 'PASS' "Disk $($disk.Number) GPT" }
    else { Add-Result 'DiskStyle' 'FAIL' "Disk $($disk.Number) $($disk.PartitionStyle) - mbr2gpt /validate /allowFullOS" }

    # CPU, RAM, space
    $cpu = Get-CimInstance Win32_Processor | Select-Object -First 1
    if ($cpu.NumberOfCores -ge 2 -and $cpu.MaxClockSpeed -ge 1000) { Add-Result 'CPU' 'PASS' "$($cpu.Name.Trim()) ($($cpu.NumberOfCores) cores)" }
    else { Add-Result 'CPU' 'FAIL' $cpu.Name.Trim() }
    $ramGB = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
    if ($ramGB -ge 4) { Add-Result 'RAM' 'PASS' "$ramGB GB" } else { Add-Result 'RAM' 'FAIL' "$ramGB GB" }
    $freeGB = [math]::Round((Get-PSDrive C).Free / 1GB, 1)
    if ($freeGB -ge $MinFreeGB) { Add-Result 'FreeSpaceC' 'PASS' "$freeGB GB" }
    else { Add-Result 'FreeSpaceC' 'FAIL' "$freeGB GB (need $MinFreeGB)" }

    # BitLocker
    $bl = Get-BitLockerVolume -MountPoint C: -ErrorAction SilentlyContinue
    if ($bl -and $bl.ProtectionStatus -eq 'On') { Add-Result 'BitLocker' 'WARN' 'On - Suspend-BitLocker -MountPoint C: -RebootCount 2' }
    else { Add-Result 'BitLocker' 'PASS' 'Not protecting C:' }

    # Activation (Windows application ID)
    $lic = Get-CimInstance SoftwareLicensingProduct -Filter "PartialProductKey IS NOT NULL AND ApplicationId='55c92734-d682-4d71-983e-d6ec3f16059f'" | Select-Object -First 1
    if ($lic -and $lic.LicenseStatus -eq 1) { Add-Result 'Activation' 'PASS' $lic.Name }
    else { Add-Result 'Activation' 'WARN' 'Not licensed - check slmgr /dli' }

    # Domain
    if ((Get-CimInstance Win32_ComputerSystem).PartOfDomain) {
        if (Test-ComputerSecureChannel) { Add-Result 'Domain' 'PASS' 'Secure channel OK' }
        else { Add-Result 'Domain' 'FAIL' 'Secure channel broken' }
    }
    else { Add-Result 'Domain' 'WARN' 'Not domain joined' }

    # Pending reboot
    $pending = (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\Component Based Servicing\RebootPending') -or
               (Test-Path 'HKLM:\SOFTWARE\Microsoft\Windows\CurrentVersion\WindowsUpdate\Auto Update\RebootRequired')
    if ($pending) { Add-Result 'PendingReboot' 'FAIL' 'Reboot before upgrading' }
    else { Add-Result 'PendingReboot' 'PASS' 'None' }

    # Summary
    $fails = @($script:Results | Where-Object Status -eq 'FAIL').Count
    $warns = @($script:Results | Where-Object Status -eq 'WARN').Count
    if ($fails) { LogError "$fails FAIL, $warns WARN - not ready"; $exitCode = 1 }
    elseif ($warns) { LogWarning "Ready with $warns warning(s)" }
    else { LogInfo 'All checks passed - ready' -ForegroundColor Green }
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
