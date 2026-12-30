#Requires -Version 5.1
<#
.SYNOPSIS
    Install/update ordered public/private development package definitions.
.NOTES
    Version: 1.0.0
    Author: CShawky
    Requires CsLib.All-Modules.ps1 and CsLib.App-Install.ps1 v1.5.2.
#>
[CmdletBinding(SupportsShouldProcess)]
param(
    [switch]$Unattended,
    [ValidateSet('Skip','Update')][string]$IfInstalled='Skip',
    [switch]$AllowReinstall,
    [switch]$NoUpdateCheck,
    [string]$PackageId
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

try {
    $all = @(Get-CsDevPackageConfiguration -IncludeExcluded)
    if ($PackageId -and -not @($all | Where-Object { $_.id -ieq $PackageId }).Count) { throw "Unknown package ID: $PackageId" }
    $selected = @($all | Where-Object { -not $_.excluded -and (-not $PackageId -or $_.id -ieq $PackageId) })
    foreach ($p in $all | Where-Object { $_.excluded }) { LogInfo "EXCLUDED: $($p.id) ($($p.Source))" }
    if ($PackageId -and -not $selected.Count) { LogInfo "Package $PackageId is excluded; nothing to do."; return }
    $inputPackages = @($selected | ForEach-Object {
        $item = @{ id=$_.id }
        if ($_.scope) { $item.scope=$_.scope }
        if ($_.installerType) { $item.installerType=$_.installerType }
        if ($_.detectPath) { $item.detectPath=$_.detectPath }
        $item
    })
    if (-not $inputPackages.Count) { LogInfo 'No packages selected.'; return }
    $summary = Install-Packages -packages $inputPackages -Unattended:$Unattended -IfInstalled $IfInstalled -AllowReinstall:$AllowReinstall -NoUpdateCheck:$NoUpdateCheck -PassSummary -WhatIf:$WhatIfPreference
    if (-not $summary.Success) { throw "Install failed or aborted: $($summary.Failed) failure(s)." }
}
catch {
    LogError $_.Exception.Message;
    throw
}
