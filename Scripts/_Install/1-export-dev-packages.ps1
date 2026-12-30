#Requires -Version 5.1
<#
.SYNOPSIS
    Export merged package inventory for Excel, read-only.
.NOTES
    Version: 1.0.0
    Author: CShawky
#>
[CmdletBinding()]
param([Parameter(Mandatory)][string]$OutputPath)
$includeDir=if ($env:CSDEV_INCLUDE) { $env:CSDEV_INCLUDE } else { Join-Path $PSScriptRoot '..\_Include' }
# Load the master include so CsDev_Scripts and CsDev_PrivateScripts are resolved.
$master=Join-Path $includeDir 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $master)) { throw "Missing: $master" }
. $master
$lib=Join-Path $includeDir 'CsLib.Package-Config.ps1'
if (-not (Test-Path -LiteralPath $lib)) { throw "Missing: $lib" }
. $lib
$all=@(Get-CsDevPackageConfiguration -IncludeExcluded)
$all | Select-Object Priority,Source,id,name,scope,excluded,installerType,detectPath,uninstallMethod,uninstallPath,cleanupPolicy |
    Export-Csv -LiteralPath $OutputPath -NoTypeInformation -Encoding UTF8
