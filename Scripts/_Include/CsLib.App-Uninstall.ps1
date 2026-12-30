#Requires -Version 5.1
<#
.SYNOPSIS
    Read-only uninstall discovery and guarded registered/native uninstall execution.
.NOTES
    Version: 1.2.0
    Author: CShawky
    Requires CsLib.All-Modules.ps1 for logging, process and elevation helpers.
#>
function Get-CsUninstallPlan {
    [CmdletBinding()]
    param([Parameter(Mandatory)][string]$Id,[Parameter(Mandatory)][string]$DisplayName,
          [ValidateSet('user','machine')][string]$Scope='user')
    $roots=if ($Scope -eq 'user') {
        @('Registry::HKEY_CURRENT_USER\Software\Microsoft\Windows\CurrentVersion\Uninstall')
    } else {
        @('Registry::HKEY_LOCAL_MACHINE\SOFTWARE\Microsoft\Windows\CurrentVersion\Uninstall',
          'Registry::HKEY_LOCAL_MACHINE\SOFTWARE\WOW6432Node\Microsoft\Windows\CurrentVersion\Uninstall')
    }
    $matches=New-Object System.Collections.Generic.List[object]
    foreach ($root in $roots) {
        if (-not (Test-Path -LiteralPath $root)) { continue }
        foreach ($key in @(Get-ChildItem -LiteralPath $root -ErrorAction Stop)) {
            $v=Get-ItemProperty -LiteralPath $key.PSPath -ErrorAction SilentlyContinue
            if (-not $v -or -not $v.DisplayName) { continue }
            if ($v.DisplayName -ieq $DisplayName -or $v.DisplayName -ilike "$DisplayName *" -or $v.DisplayName -ilike "$DisplayName (*") {
                $matches.Add([pscustomobject]@{Name=$v.DisplayName;Key=$key.PSPath;
                    UninstallString=[string]$v.UninstallString;QuietUninstallString=[string]$v.QuietUninstallString;
                    WindowsInstaller=([int]$v.WindowsInstaller -eq 1)})
            }
        }
    }
    if ($matches.Count -gt 1) { return [pscustomobject]@{Id=$Id;Scope=$Scope;Method='Ambiguous';Detail='Multiple matching registry entries';Registration=$null} }
    if ($matches.Count -eq 1) { return [pscustomobject]@{Id=$Id;Scope=$Scope;Method='Registered';Detail=$matches[0].UninstallString;Registration=$matches[0]} }
    if ($Id -eq 'Oven-sh.Bun' -and $Scope -eq 'user') {
        $root=Join-Path ([Environment]::GetFolderPath('UserProfile')) '.bun'
        $exe=Join-Path $root 'bin\bun.exe'
        if (Test-Path -LiteralPath $exe -PathType Leaf) {
            $native=Join-Path $root 'uninstall.ps1'
            $method=if (Test-Path -LiteralPath $native -PathType Leaf) { 'NativeReview' } else { 'BunFallback' }
            return [pscustomobject]@{Id=$Id;Scope=$Scope;Method=$method;Detail=$exe;Registration=$null}
        }
    }
    if (Get-Command winget -ErrorAction SilentlyContinue) {
        $output=(& winget list --id $Id --exact --scope $Scope --accept-source-agreements 2>&1 | Out-String)
        if ($LASTEXITCODE -eq 0 -and $output -match [regex]::Escape($Id)) {
            return [pscustomobject]@{Id=$Id;Scope=$Scope;Method='WinGet';Detail=$Id;Registration=$null}
        }
    }
    [pscustomobject]@{Id=$Id;Scope=$Scope;Method='NotFound';Detail='No supported installation found';Registration=$null}
}
function Invoke-CsUninstallPlan {
    [CmdletBinding(SupportsShouldProcess)]
    param([Parameter(Mandatory)]$Plan)
    if ($Plan.Method -in @('NotFound','Ambiguous','NativeReview')) {
        LogWarning "Manual review required: $($Plan.Id), $($Plan.Method): $($Plan.Detail)"
        return $false
    }
    if (-not $PSCmdlet.ShouldProcess($Plan.Id,"Uninstall via $($Plan.Method)")) { return $true }
    if ((Read-Host "Uninstall $($Plan.Id) using $($Plan.Method)? Type YES") -cne 'YES') { return $true }
    switch ($Plan.Method) {
        'WinGet' {
            & winget uninstall --id $Plan.Id --exact --scope $Plan.Scope --accept-source-agreements | Out-Host
            return ($LASTEXITCODE -eq 0)
        }
        'Registered' {
            $r=$Plan.Registration
            $text=if ($r.QuietUninstallString) { $r.QuietUninstallString } else { $r.UninstallString }
            $m=[regex]::Match($text,'(?i)\{[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}\}')
            if (-not $r.WindowsInstaller -or -not $m.Success -or $text -notmatch '(?i)msiexec') {
                LogWarning "Unreviewed registered command not executed: $text"; return $false
            }
            & msiexec.exe /x $m.Value /passive /norestart | Out-Host
            return ($LASTEXITCODE -eq 0 -or $LASTEXITCODE -eq 3010)
        }
        'BunFallback' {
            if (Test-IsAdmin) { throw 'Bun fallback requires unelevated owner session.' }
            $exe=$Plan.Detail; $bin=Split-Path -Parent $exe; $root=Split-Path -Parent $bin
            foreach ($path in @($root,$bin,$exe)) {
                $item=Get-Item -LiteralPath $path -Force -ErrorAction Stop
                if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked path refused: $path" }
            }
            Request-CsProcessStopByExecutableRoot -PathRoot @($exe)
            foreach ($name in @('bun.exe','bunx.exe')) {
                $file=Join-Path $bin $name
                if (Test-Path -LiteralPath $file -PathType Leaf) {
                    $item=Get-Item -LiteralPath $file -Force
                    if ($item.Attributes -band [IO.FileAttributes]::ReparsePoint) { throw "Linked executable refused: $file" }
                    Remove-Item -LiteralPath $file -Force -ErrorAction Stop
                }
            }
            if (Test-Path -LiteralPath $exe) { throw 'Bun executable remains.' }
            $old=[Environment]::GetEnvironmentVariable('Path','User')
            $new=(@($old -split ';' | Where-Object { $_ -and $_.Trim().TrimEnd('\') -ine $bin.TrimEnd('\') }) -join ';')
            if ($old -cne $new) { [Environment]::SetEnvironmentVariable('Path',$new,'User') }
            LogInfo 'Removed Bun executables and User PATH entry; cache/config preserved.'
            return $true
        }
    }
    return $false
}
