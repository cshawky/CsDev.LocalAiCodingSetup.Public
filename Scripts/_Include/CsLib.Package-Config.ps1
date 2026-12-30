#Requires -Version 5.1
<#
.SYNOPSIS
    Ordered public/private PSD1 package definitions, validated and merged.
.NOTES
    Version: 1.0.0
    Author: CShawky
    Private exclusions override public inclusion. Public exclusion is irreversible.
#>
function Get-CsPackageConfigPaths {
    [CmdletBinding()]
    param()
    $publicRoot = if ($env:CSDEV_SCRIPTS) { $env:CSDEV_SCRIPTS } elseif ($CsDev_Scripts) { $CsDev_Scripts } else { throw 'CSDEV_SCRIPTS or CsDev_Scripts is required.' }
    $privateRoot = if ($env:CSDEV_PRIVATESCRIPTS) { $env:CSDEV_PRIVATESCRIPTS } elseif ($CsDev_PrivateScripts) { $CsDev_PrivateScripts } else { throw 'CSDEV_PRIVATESCRIPTS or CsDev_PrivateScripts is required.' }
    [pscustomobject]@{
        Public = Join-Path $publicRoot '_Install\Packages.psd1'
        Private = Join-Path $privateRoot '_Install\Packages.psd1'
    }
}
function Read-CsPackageFile {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Path,[Parameter(Mandatory)][string]$Source,[switch]$Optional)
    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) {
        if ($Optional) { return @() }
        throw "Missing $Source package configuration: $Path"
    }
    $data = Import-PowerShellDataFile -LiteralPath $Path -ErrorAction Stop
    if (-not $data.ContainsKey('Packages') -or $null -eq $data.Packages) { throw "Packages array required in $Path" }
    $seen = @{}
    $allowed = @('id','name','scope','installerType','detectPath','excluded','uninstallMethod','uninstallPath','cleanupPolicy')
    $output = New-Object System.Collections.Generic.List[object]
    foreach ($p in $data.Packages) {
        if ($p -isnot [System.Collections.IDictionary] -or -not $p.id -or $p.id -isnot [string]) { throw "Invalid package in $Path" }
        $id = $p.id.Trim()
        if ($id -notmatch '^[A-Za-z0-9][A-Za-z0-9._-]*$') { throw "Invalid package ID: $id" }
        if ($seen.ContainsKey($id)) { throw "Duplicate package ID $id in $Path" }
        $seen[$id] = $true
        foreach ($key in $p.Keys) { if ($allowed -notcontains $key) { throw "Unknown property '$key' on $id in $Path" } }
        if ($p.Contains('excluded') -and $p.excluded -isnot [bool]) { throw "excluded must be Boolean: $id" }
        if ($p.scope -and $p.scope -notin @('machine','user')) { throw "Invalid scope for $id" }
        if ($p.cleanupPolicy -and $p.cleanupPolicy -notin @('Preserve','Prompt','Remove')) { throw "Invalid cleanupPolicy for $id" }
        $copy = [ordered]@{}
        foreach ($key in $p.Keys) { $copy[$key] = $p[$key] }
        $output.Add([pscustomobject]@{Id=$id; Values=$copy; Source=$Source})
    }
    return $output.ToArray()
}
function Get-CsDevPackageConfiguration {
    [CmdletBinding()]
    param([switch]$IncludeExcluded,[string]$PublicPath,[string]$PrivatePath)
    if (-not $PublicPath -or -not $PrivatePath) {
        $paths = Get-CsPackageConfigPaths
        if (-not $PublicPath) { $PublicPath = $paths.Public }
        if (-not $PrivatePath) { $PrivatePath = $paths.Private }
    }
    $public = @(Read-CsPackageFile -Path $PublicPath -Source 'Public')
    $private = @(Read-CsPackageFile -Path $PrivatePath -Source 'Private' -Optional)
    $map = @{}
    $order = New-Object System.Collections.Generic.List[string]
    foreach ($p in $public) {
        $map[$p.Id] = $p
        $order.Add($p.Id)
    }
    foreach ($p in $private) {
        if ($map.ContainsKey($p.Id)) {
            $existing = $map[$p.Id]
            if ($existing.Values.Contains('excluded') -and $existing.Values.excluded -eq $true -and
                $p.Values.Contains('excluded') -and $p.Values.excluded -eq $false) {
                throw "Forbidden override: public package '$($p.Id)' is excluded and private configuration attempts to include it."
            }
            $merged = [ordered]@{}
            foreach ($key in $existing.Values.Keys) { $merged[$key] = $existing.Values[$key] }
            foreach ($key in $p.Values.Keys) { $merged[$key] = $p.Values[$key] }
            $map[$p.Id] = [pscustomobject]@{ Id=$p.Id; Values=$merged; Source='Public+Private' }
        } else {
            $map[$p.Id] = $p
            $order.Add($p.Id)
        }
    }
    $index = 0
    foreach ($id in $order) {
        $index++
        $p = $map[$id]
        $v = $p.Values
        $excluded = ($v.Contains('excluded') -and $v.excluded -eq $true)
        if ($excluded -and -not $IncludeExcluded) { continue }
        [pscustomobject]@{
            Priority=$index; Source=$p.Source; id=$id
            name=if ($v.Contains('name')) { [string]$v.name } else { $id }
            scope=if ($v.Contains('scope')) { [string]$v.scope } else { '' }
            installerType=if ($v.Contains('installerType')) { [string]$v.installerType } else { '' }
            detectPath=if ($v.Contains('detectPath')) { [string]$v.detectPath } else { '' }
            excluded=$excluded
            uninstallMethod=if ($v.Contains('uninstallMethod')) { [string]$v.uninstallMethod } else { '' }
            uninstallPath=if ($v.Contains('uninstallPath')) { [string]$v.uninstallPath } else { '' }
            cleanupPolicy=if ($v.Contains('cleanupPolicy')) { [string]$v.cleanupPolicy } else { 'Preserve' }
        }
    }
}
