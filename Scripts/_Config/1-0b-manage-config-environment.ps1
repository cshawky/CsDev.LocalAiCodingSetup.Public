#Requires -Version 5.1
<#
.SYNOPSIS
  Launch an isolated public-release test PowerShell session.
.DESCRIPTION
  TestPublic only. Does not modify persistent machine/user environment, PATH or Git.
  Child process uses C:\Dev\_Config.Public and CSDEV_TESTPUBLIC=True.
.NOTES
  Version: 0.1.7
  Author: CShawky
  Last Modified: 2026-12-29
  Changes: Removed Status/Repair; process-only public testing.
#>
[CmdletBinding(SupportsShouldProcess=$true)]
param([ValidateSet('TestPublic')][string]$Action='TestPublic',[string]$BasePath='C:\Dev')
$ErrorActionPreference='Stop'
$includePath=Join-Path (Join-Path $PSScriptRoot '..\_Include') 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $includePath -PathType Leaf)) { Write-Error "CsLib missing: $includePath"; exit 1 }
$savedWhatIf=$WhatIfPreference
try { $WhatIfPreference=$false; . $includePath }
finally { $WhatIfPreference=$savedWhatIf }
try {
  $base=[IO.Path]::GetFullPath($BasePath).TrimEnd('\')
  $config=Join-Path $base '_Config.Public'
  $scripts=Join-Path $config 'Scripts'
  if (-not (Test-Path -LiteralPath $scripts -PathType Container)) { LogError "Public scripts folder missing: $scripts"; exit 1 }
  if (-not (Get-Command git -ErrorAction SilentlyContinue)) { LogError 'Git not available'; exit 1 }
  $gitRoot=& git -C $config rev-parse --show-toplevel 2>$null
  if ($LASTEXITCODE -ne 0 -or [IO.Path]::GetFullPath($gitRoot).TrimEnd('\') -ine $config) {
    LogError "Public checkout root mismatch: $gitRoot"; exit 1
  }
  $branch=& git -C $config branch --show-current
  LogInfo "Public checkout: $config; branch=$branch"
  if (-not $PSCmdlet.ShouldProcess($config,'Launch process-local TestPublic shell')) { LogInfo 'Launch skipped'; return }
  $shell=Join-Path $PSHOME 'powershell.exe'
  if (-not (Test-Path -LiteralPath $shell)) { LogError "Windows PowerShell missing: $shell"; exit 1 }
  $tempFile=Join-Path ([IO.Path]::GetTempPath()) ('CsDevPublicTest-{0}.ps1' -f [guid]::NewGuid().ToString('N'))
  $values=[ordered]@{
    CSDEV_BASE=$base; CSDEV_CONFIG=$config; CSDEV_PRIVATE=(Join-Path $base '_Private')
    CSDEV_TEMP=(Join-Path $base 'Temp'); CSDEV_SCRIPTS=$scripts
    CSDEV_PRIVATESCRIPTS=(Join-Path (Join-Path $base '_Private') 'Scripts')
    CSDEV_INCLUDE=(Join-Path $scripts '_Include'); CSDEV_INSTALL=(Join-Path $scripts '_Install')
    CSDEV_TEMPLATES=(Join-Path $scripts '_Templates'); CSDEV_TESTPUBLIC='True'
  }
  $lines=New-Object 'System.Collections.Generic.List[string]'
  [void]$lines.Add('$ErrorActionPreference = ''Stop''')
  $quotedInclude=$includePath.Replace("'","''")
  [void]$lines.Add((". '{0}'" -f $quotedInclude))
  foreach ($name in $values.Keys) {
    $value=([string]$values[$name]).Replace("'","''")
    [void]$lines.Add(('$env:{0} = ''{1}''' -f $name,$value))
  }
  [void]$lines.Add('$machine=[Environment]::GetEnvironmentVariable(''Path'',''Machine'')')
  [void]$lines.Add('$user=[Environment]::GetEnvironmentVariable(''Path'',''User'')')
  [void]$lines.Add('$env:Path="$env:CSDEV_PRIVATESCRIPTS;$env:CSDEV_SCRIPTS;$machine;$user"')
  [void]$lines.Add('Set-Location -LiteralPath $env:CSDEV_CONFIG')
  [void]$lines.Add('LogWarning ''PUBLIC TEST SESSION: no persistent environment changes''')
  [void]$lines.Add('LogInfo "Config: $env:CSDEV_CONFIG; TestPublic=$env:CSDEV_TESTPUBLIC"')
  [void]$lines.Add('git status --short --branch; git remote -v')
  [void]$lines.Add('LogInfo ''Close this shell to leave public test mode.''')
  $lines | Set-Content -LiteralPath $tempFile -Encoding UTF8
  try { LogInfo "Launching test shell: $config"; & $shell -NoLogo -NoExit -NoProfile -File $tempFile }
  finally { if (Test-Path -LiteralPath $tempFile) { Remove-Item -LiteralPath $tempFile -Force } }
} catch {
  LogError "TestPublic failed: $($_.Exception.Message)"
  exit 1
}
