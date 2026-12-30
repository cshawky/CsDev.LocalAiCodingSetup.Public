#Requires -Version 5.1
<#
.SYNOPSIS
  Configure machine-wide CsDev defaults and remove current-account overrides.
.DESCRIPTION
  Machine-first setup. Validates before writing, backs up registry values, applies
  changes and attempts rollback on unexpected failures. Does not edit other users'
  profiles. CSDEV_TESTPUBLIC=True in the process aborts before changes.
.PARAMETER BasePath
  Machine base folder; default existing machine CSDEV_BASE, else C:\Dev.
.PARAMETER BackupDirectory
  Folder for timestamped JSON backups (default ProgramData\CsDev\EnvironmentBackups).
.NOTES
  Version: 1.2.2
  Author: CShawky
  Last Modified: 2026-12-29
  Changes: Preflight, backup/rollback, machine PATH and current-account cleanup.
  Windows PowerShell 5.1; Windows validation required.
#>
[CmdletBinding(SupportsShouldProcess=$true,ConfirmImpact='High')]
param([string]$BasePath,[string]$BackupDirectory=(Join-Path $env:ProgramData 'CsDev\EnvironmentBackups'))
$ErrorActionPreference='Stop'
$includePath=Join-Path (Join-Path $PSScriptRoot '..\_Include') 'CsLib.All-Modules.ps1'
if (-not (Test-Path -LiteralPath $includePath -PathType Leaf)) { Write-Error "CsLib missing: $includePath"; exit 1 }
$savedWhatIf=$WhatIfPreference
try { $WhatIfPreference=$false; . $includePath }
finally { $WhatIfPreference=$savedWhatIf }
function Normalize-Path([string]$Path) {
  if ([string]::IsNullOrWhiteSpace($Path)) { return '' }
  return [Environment]::ExpandEnvironmentVariables($Path).Trim().TrimEnd('\').ToLowerInvariant()
}
function Get-RawPath([Microsoft.Win32.RegistryKey]$Key) {
  return [string]$Key.GetValue('Path','',[Microsoft.Win32.RegistryValueOptions]::DoNotExpandEnvironmentNames)
}
function Set-RawPath([Microsoft.Win32.RegistryKey]$Key,[string]$Value) {
  $Key.SetValue('Path',$Value,[Microsoft.Win32.RegistryValueKind]::ExpandString)
}
function New-CleanPath([string]$Raw,[string[]]$Managed,[string[]]$Prepend) {
  $list=New-Object 'System.Collections.Generic.List[string]'
  foreach ($entry in $Prepend) { [void]$list.Add($entry) }
  foreach ($entry in ($Raw -split ';')) {
    if ([string]::IsNullOrWhiteSpace($entry)) { continue }
    $remove=$false
    foreach ($candidate in $Managed) {
      if ((Normalize-Path $entry) -eq (Normalize-Path $candidate)) { $remove=$true; break }
    }
    if (-not $remove) { [void]$list.Add($entry) }
  }
  return ($list -join ';')
}
$machineKey=$null; $userKey=$null; $backup=$null; $mutationStarted=$false; $success=$false
try {
  LogInfo '=== Machine CsDev environment setup v1.2.2 ===' -ForegroundColor Cyan
  if ($env:CSDEV_TESTPUBLIC -ieq 'True') { LogError 'TestPublic active: setup refused; no changes.'; exit 1 }
  $identity=[Security.Principal.WindowsIdentity]::GetCurrent()
  $principal=New-Object Security.Principal.WindowsPrincipal($identity)
  if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
    LogError 'Elevated Windows PowerShell required'; exit 1
  }
  if (-not $BasePath) { $BasePath=[Environment]::GetEnvironmentVariable('CSDEV_BASE','Machine') }
  if (-not $BasePath) { $BasePath='C:\Dev' }
  $BasePath=[IO.Path]::GetFullPath($BasePath).TrimEnd('\')
  if (-not (Test-Path -LiteralPath $BasePath -PathType Container)) { LogError "Base folder missing: $BasePath"; exit 1 }
  $config=Join-Path $BasePath '_Config'
  $scripts=Join-Path $config 'Scripts'
  if (-not (Test-Path -LiteralPath $scripts -PathType Container)) { LogError "Scripts folder missing: $scripts"; exit 1 }
  $private=Join-Path $BasePath '_Private'
  $privScripts=Join-Path $private 'Scripts'
  $vars=[ordered]@{
    CSDEV_BASE=$BasePath; CSDEV_CONFIG=$config; CSDEV_PRIVATE=$private
    CSDEV_TEMP=(Join-Path $BasePath 'Temp'); CSDEV_SCRIPTS=$scripts
    CSDEV_PRIVATESCRIPTS=$privScripts; CSDEV_INCLUDE=(Join-Path $scripts '_Include')
    CSDEV_INSTALL=(Join-Path $scripts '_Install'); CSDEV_TEMPLATES=(Join-Path $scripts '_Templates')
  }
  $machineKey=[Microsoft.Win32.Registry]::LocalMachine.OpenSubKey('SYSTEM\CurrentControlSet\Control\Session Manager\Environment',$true)
  $userKey=[Microsoft.Win32.Registry]::CurrentUser.OpenSubKey('Environment',$true)
  if ($null -eq $machineKey -or $null -eq $userKey) { LogError 'Cannot open machine or current-user environment registry key'; exit 1 }
  $oldMachinePath=Get-RawPath $machineKey
  $oldUserPath=Get-RawPath $userKey
  $managed=@()
  foreach ($folder in @('_Config','_Config.Private','_Config.Public')) {
    $managed+=Join-Path (Join-Path $BasePath $folder) 'Scripts'
  }
  $managed+=$privScripts
  $newMachinePath=New-CleanPath $oldMachinePath $managed @($privScripts,$scripts)
  $newUserPath=New-CleanPath $oldUserPath $managed @()
  $backup=[ordered]@{ Date=(Get-Date).ToString('o'); Account=$identity.Name; BasePath=$BasePath
    MachineVariables=@{}; UserVariables=@{}; MachinePath=$oldMachinePath; UserPath=$oldUserPath }
  foreach ($name in $vars.Keys) {
    $backup.MachineVariables[$name]=[Environment]::GetEnvironmentVariable($name,'Machine')
    $backup.UserVariables[$name]=[Environment]::GetEnvironmentVariable($name,'User')
    if (-not (Test-Path -LiteralPath $vars[$name])) { LogWarning "Folder missing (not created): $($vars[$name])" }
  }
  LogInfo "Current elevated identity: $($identity.Name)"
  LogWarning 'Current-user cleanup applies ONLY to this identity; other user profiles are untouched.'
  LogInfo "Machine PATH change: $($newMachinePath -cne $oldMachinePath); current-user PATH change: $($newUserPath -cne $oldUserPath)"
  if (-not $PSCmdlet.ShouldProcess('Machine environment and current elevated user overrides','Apply CsDev configuration')) {
    LogInfo 'No changes made (WhatIf or declined)'; return
  }
  if (-not (Test-Path -LiteralPath $BackupDirectory)) { [void](New-Item -ItemType Directory -Path $BackupDirectory -Force) }
  $backupFile=Join-Path $BackupDirectory ('CsDevEnvironment-{0}-{1}.json' -f (Get-Date -Format 'yyyyMMdd-HHmmss'),[guid]::NewGuid().ToString('N').Substring(0,8))
  $backup | ConvertTo-Json -Depth 6 | Set-Content -LiteralPath $backupFile -Encoding UTF8
  LogInfo "Backup created: $backupFile"
  $mutationStarted=$true
  foreach ($name in $vars.Keys) {
    if ($backup.MachineVariables[$name] -cne $vars[$name]) {
      LogInfo "Machine set: $name = $($vars[$name])"
      [Environment]::SetEnvironmentVariable($name,$vars[$name],'Machine')
    }
  }
  if ($newMachinePath -cne $oldMachinePath) { LogInfo 'Updating machine PATH'; Set-RawPath $machineKey $newMachinePath }
  foreach ($name in $vars.Keys) {
    if ($null -ne $backup.UserVariables[$name]) {
      LogWarning "Removing current-account override: $name"
      [Environment]::SetEnvironmentVariable($name,$null,'User')
    }
  }
  if ($newUserPath -cne $oldUserPath) { LogInfo 'Removing recognized legacy CsDev entries from current-user PATH'; Set-RawPath $userKey $newUserPath }
  foreach ($name in $vars.Keys) { [Environment]::SetEnvironmentVariable($name,$vars[$name],'Process') }
  $env:Path=[Environment]::ExpandEnvironmentVariables($newMachinePath+';'+$newUserPath)
  $success=$true
  LogInfo 'Completed. Restart terminals and IDEs; other user profiles may need separate cleanup.' -ForegroundColor Green
} catch {
  LogError "Setup failed: $($_.Exception.Message)"
  if ($mutationStarted -and $null -ne $backup) {
    LogWarning 'Attempting rollback from in-memory backup.'
    try {
      foreach ($name in $backup.MachineVariables.Keys) { [Environment]::SetEnvironmentVariable($name,$backup.MachineVariables[$name],'Machine') }
      foreach ($name in $backup.UserVariables.Keys) { [Environment]::SetEnvironmentVariable($name,$backup.UserVariables[$name],'User') }
      if ($machineKey) { Set-RawPath $machineKey $backup.MachinePath }
      if ($userKey) { Set-RawPath $userKey $backup.UserPath }
      LogWarning 'Rollback attempted; inspect environment values before retrying.'
    } catch { LogError "Rollback incomplete: $($_.Exception.Message)" }
  }
} finally {
  if ($machineKey) { $machineKey.Close() }
  if ($userKey) { $userKey.Close() }
}
if (-not $success) { exit 1 }
