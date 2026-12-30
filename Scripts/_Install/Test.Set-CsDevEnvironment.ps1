<#
.SYNOPSIS
    Read-only checks for Set-CsDevEnvironment.ps1. Exit code 1 on any failure.
#>
$script:Fail = 0
function Check {
    param([string]$Name, [bool]$Ok, [string]$Detail = '')
    if ($Ok) { Write-Host "[PASS] $Name" -ForegroundColor Green }
    else     { Write-Host "[FAIL] $Name $Detail" -ForegroundColor Red; $script:Fail++ }
}
function Get-NormPath { param([string]$Path) [Environment]::ExpandEnvironmentVariables($Path).Trim().TrimEnd('\').ToLowerInvariant() }

$base = [Environment]::GetEnvironmentVariable('CsDev_Base', 'User')
Check 'CsDev_Base set' ([bool]$base)
if (-not $base) { exit 1 }
Check 'CsDev_Base exists' (Test-Path -LiteralPath $base -PathType Container)

$expect = [ordered]@{
    CsDev_Config         = '_Config'
    CsDev_Private        = '_Private'
    CsDev_Temp           = 'Temp'
    CsDev_Scripts        = '_Config\Scripts'
    CsDev_PrivateScripts = '_Private\Scripts'
    CsDev_Include        = '_Config\Scripts\_Include'
    CsDev_Install        = '_Config\Scripts\_Install'
    CsDev_Templates      = '_Config\Scripts\_Templates'
}
foreach ($k in $expect.Keys) {
    $v = [Environment]::GetEnvironmentVariable($k, 'User')
    Check "$k value"  ($v -eq (Join-Path $base $expect[$k])) "($v)"
    Check "$k folder" ([bool]$v -and (Test-Path -LiteralPath $v -PathType Container)) "($v)"
}

# PATH checks
$key  = [Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment')
$raw  = [string]$key.GetValue('Path', '', [Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
$key.Close()
$norm = @($raw -split ';' | Where-Object { $_.Trim() } | ForEach-Object { Get-NormPath $_ })

$iPriv = $norm.IndexOf((Get-NormPath ([Environment]::GetEnvironmentVariable('CsDev_PrivateScripts', 'User'))))
$iScr  = $norm.IndexOf((Get-NormPath ([Environment]::GetEnvironmentVariable('CsDev_Scripts', 'User'))))
Check 'PATH has CsDev_PrivateScripts' ($iPriv -ge 0)
Check 'PATH has CsDev_Scripts'        ($iScr -ge 0)
Check 'PATH order: Private before Scripts' (($iPriv -ge 0) -and ($iPriv -lt $iScr))
Check 'No duplicate CsDev PATH entries' (@($norm | Where-Object { $_ -like (Get-NormPath $base) + '*' } | Group-Object | Where-Object Count -gt 1).Count -eq 0)
Check 'No stale tilde entries in PATH' (@($norm | Where-Object { $_.StartsWith((Get-NormPath $base)) -and $_ -match '\\~' }).Count -eq 0)

if ($script:Fail) { Write-Host "$script:Fail check(s) failed." -ForegroundColor Red; exit 1 }
Write-Host 'All checks passed.' -ForegroundColor Green
