#Requires -Version 5.1
<#
.SYNOPSIS
    Read-only by default. Uninstall included packages using registered/native mechanisms.
.NOTES
    Version: 1.2.0
    Author: CShawky
    Multi-user removal must run as the affected user; machine removal requires elevation.
#>
[CmdletBinding(SupportsShouldProcess)]
param([switch]$Execute,[switch]$PerUser,[string]$TargetSid,[string]$PackageId,[switch]$Quiet)
if ($Quiet) { $PSDefaultParameterValues=@{'LogInfo:Quiet'=$true}; $ProgressPreference='SilentlyContinue' }
$includeDir = if ($env:CSDEV_INCLUDE) { $env:CSDEV_INCLUDE } else { Join-Path $PSScriptRoot '..\_Include' }
$master=Join-Path $includeDir 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $master)) { throw "Missing: $master" }
$savedWhatIf=$WhatIfPreference; $WhatIfPreference=$false
. $master
$WhatIfPreference=$savedWhatIf
foreach ($module in @('CsLib.Package-Config.ps1','CsLib.App-Uninstall.ps1')) {
    $file=Join-Path $includeDir $module
    if (-not (Test-Path -LiteralPath $file)) { throw "Missing: $file" }
    . $file
}
$exitCode=0
try {
    $sid=[Security.Principal.WindowsIdentity]::GetCurrent().User.Value
    if ($PerUser) {
        if (Test-IsAdmin) { throw 'Per-user execution must be unelevated.' }
        if ($Execute -and $TargetSid -cne $sid) { throw 'TargetSid must equal current user SID.' }
    } else {
        if ($TargetSid) { throw 'TargetSid requires -PerUser.' }
        if ($Execute -and -not (Test-IsAdmin)) { throw 'Machine uninstall requires elevation.' }
    }
    $all=@(Get-CsDevPackageConfiguration -IncludeExcluded)
    if ($PackageId -and -not @($all | Where-Object { $_.id -ieq $PackageId }).Count) { throw "Unknown package ID: $PackageId" }
    $scope=if ($PerUser) { 'user' } else { 'machine' }
    foreach ($p in $all) {
        if ($PackageId -and $p.id -ine $PackageId) { continue }
        if ($p.excluded) { LogInfo "EXCLUDED: $($p.id)"; continue }
        if ($p.scope -and $p.scope -ne $scope) { LogInfo "SCOPE SKIP: $($p.id), configured $($p.scope)"; continue }
        $plan=Get-CsUninstallPlan -Id $p.id -DisplayName $p.name -Scope $scope
        LogInfo ("PLAN: {0}; source={1}; scope={2}; method={3}; detail={4}" -f $p.id,$p.Source,$scope,$plan.Method,$plan.Detail)
        if (-not $Execute -or $plan.Method -eq 'NotFound') { continue }
        if (-not (Invoke-CsUninstallPlan -Plan $plan -WhatIf:$WhatIfPreference)) { $exitCode=1 }
    }
    LogWarning 'Residual data preserved. Cross-user removal requires an affected-user session.'
} catch { LogError $_.Exception.Message; LogException 'Uninstall failed' -ErrorRecord $_; $exitCode=1 }
finally { LogInfo "Exiting with code: $exitCode"; exit $exitCode }
