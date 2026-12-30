#Requires -Version 5.1
<#
.SYNOPSIS
    Initialise missing private configuration from the public template, without overwriting.
.NOTES
    Version: 1.0.0
    Author: CShawky
#>
[CmdletBinding(SupportsShouldProcess)]
param()
$publicRoot=if ($env:CSDEV_SCRIPTS) { $env:CSDEV_SCRIPTS } else { Join-Path $PSScriptRoot '..' }
$privateRoot=if ($env:CSDEV_PRIVATESCRIPTS) { $env:CSDEV_PRIVATESCRIPTS } else { throw 'Set CSDEV_PRIVATESCRIPTS to the private Scripts directory.' }
$source=Join-Path $publicRoot '_Install\_Templates\Packages.Private.psd1'
$destination=Join-Path $privateRoot '_Install\Packages.psd1'
if (-not (Test-Path -LiteralPath $source -PathType Leaf)) { throw "Missing template: $source" }
if (Test-Path -LiteralPath $destination) { Write-Host "Preserved existing private configuration: $destination"; return }
if ($PSCmdlet.ShouldProcess($destination,'Create private package configuration')) {
    $dir=Split-Path -Parent $destination
    if (-not (Test-Path -LiteralPath $dir)) { New-Item -ItemType Directory -Path $dir -Force -ErrorAction Stop | Out-Null }
    Copy-Item -LiteralPath $source -Destination $destination -ErrorAction Stop
    Write-Host "Created: $destination"
}
