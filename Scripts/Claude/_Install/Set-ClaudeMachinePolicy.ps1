#Requires -Version 5.1
<#
.SYNOPSIS
    Configure restrictive machine policy for Claude Desktop and Claude Code.
.DESCRIPTION
    Windows PowerShell 5.1. Uses CsLib.All-Modules.ps1 from ../_Include.
    Desktop: HKLM policy. Code: C:\Program Files\ClaudeCode\managed-settings.json.
    Preserves unrelated existing settings, backs up before changing, supports -WhatIf.
    Does not change Microsoft Store policy, firewall rules, or user settings.
.NOTES
    Version:       0.0.1
    Author:        CShawky
    Last Modified: 2026-12-30
    Status:        Draft - requires Windows validation
    Changes:       0.0.1 Initial review artifact
#>
[CmdletBinding(SupportsShouldProcess = $true, ConfirmImpact = 'High')]
param([switch]$Quiet)
if ($Quiet) {
    $PSDefaultParameterValues = @{ 'LogInfo:Quiet' = $true }
    $ProgressPreference = 'SilentlyContinue'
}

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

# RunAsAdmin relaunches and exits the original process. In -WhatIf mode,
# do not elevate; preview the desired changes instead.
if (-not $WhatIfPreference -and -not (Test-IsAdmin)) { RunAsAdmin }
$exitCode = 0
$desktopKey = 'HKLM:\SOFTWARE\Policies\Claude'
$codeDirectory = Join-Path $env:ProgramFiles 'ClaudeCode'
$codeFile = Join-Path $codeDirectory 'managed-settings.json'
$backupRoot = Join-Path $CsDev_Temp 'ClaudePolicyBackups'

function Set-CsRegistryDword {
    [CmdletBinding(SupportsShouldProcess = $true)]
    param([string]$Path, [string]$Name, [int]$Value)
    $current = $null
    if (Test-Path -LiteralPath $Path) {
        $current = (Get-ItemProperty -LiteralPath $Path -Name $Name -ErrorAction SilentlyContinue).$Name
    }
    if ($null -ne $current -and [int]$current -eq $Value) {
        LogInfo "Unchanged: $Path\$Name = $Value"
        return
    }
    if ($PSCmdlet.ShouldProcess("$Path\$Name", "Set DWORD $Value")) {
        if (-not (Test-Path -LiteralPath $Path)) { New-Item -Path $Path -Force -ErrorAction Stop | Out-Null }
        New-ItemProperty -Path $Path -Name $Name -PropertyType DWord -Value $Value -Force -ErrorAction Stop | Out-Null
        LogInfo "Set: $Path\$Name = $Value"
    }
}

try {
    LogInfo "Starting Claude machine policy configuration. WhatIf=$WhatIfPreference"
    if (-not (Test-IsAdmin)) {
        if ($WhatIfPreference) { LogWarning 'Preview only: elevation required for actual changes.' }
        else { LogError 'Administrator privileges required.'; exit 1 }
    }
    $desktopPolicy = [ordered]@{
        disableAutoUpdates = 1
        isDesktopExtensionEnabled = 1
        isDesktopExtensionDirectoryEnabled = 1
        isLocalDevMcpEnabled = 0
        secureVmFeaturesEnabled = 1
        computerUseEnabled = 0
        quickWriteEnabled = 0
    }
    # Preserve Desktop Code access: CLI restrictions are enforced separately.
    # Disabling this would remove a useful workflow; set to 0 manually if required.
    if ($PSCmdlet.ShouldProcess($desktopKey, 'Prepare backup before policy changes')) {
        EnsureDirectory -Path $backupRoot
        if (Test-Path -LiteralPath $desktopKey) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
            $regBackup = Join-Path $backupRoot "ClaudeDesktop-$stamp.reg"
            $nativePath = 'HKLM\SOFTWARE\Policies\Claude'
            & reg.exe export $nativePath $regBackup /y | Out-Null
            if ($LASTEXITCODE -ne 0) { throw 'Registry policy backup failed; refusing changes.' }
            LogInfo "Backed up Desktop policy: $regBackup"
        }
    }
    foreach ($entry in $desktopPolicy.GetEnumerator()) {
        Set-CsRegistryDword -Path $desktopKey -Name $entry.Key -Value $entry.Value
    }

    # Merge existing JSON rather than replacing custom managed settings.
    $policy = @{}
    if (Test-Path -LiteralPath $codeFile -PathType Leaf) {
        LogInfo "Reading existing Code policy: $codeFile"
        $raw = Get-Content -LiteralPath $codeFile -Raw -ErrorAction Stop
        $parsed = ConvertFrom-Json -InputObject $raw -ErrorAction Stop
        if ($null -eq $parsed -or $parsed -isnot [pscustomobject]) { throw 'Managed settings root must be a JSON object.' }
        foreach ($p in $parsed.PSObject.Properties) { $policy[$p.Name] = $p.Value }
    }
    $environment = @{}
    if ($policy.ContainsKey('env') -and $null -ne $policy['env']) {
        if ($policy['env'] -isnot [pscustomobject]) { throw 'Existing env must be a JSON object.' }
        foreach ($p in $policy['env'].PSObject.Properties) { $environment[$p.Name] = $p.Value }
    }
    foreach ($name in @('DISABLE_UPDATES','DISABLE_TELEMETRY','DISABLE_ERROR_REPORTING','CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC','DISABLE_NON_ESSENTIAL_MODEL_CALLS')) {
        $environment[$name] = '1'
    }
    $policy['env'] = $environment
    $policy['disableAutoMode'] = $true
    $policy['disableRemoteControl'] = $true
    $policy['disableClaudeAiConnectors'] = $true
    $policy['permissions'] = if ($policy.ContainsKey('permissions') -and $null -ne $policy['permissions']) { $policy['permissions'] } else { @{} }
    if ($policy['permissions'] -is [pscustomobject]) {
        $p = @{}; foreach ($item in $policy['permissions'].PSObject.Properties) { $p[$item.Name] = $item.Value }; $policy['permissions'] = $p
    }
    if ($policy['permissions'] -isnot [hashtable]) { throw 'Existing permissions must be a JSON object.' }
    $policy['permissions']['disableBypassPermissionsMode'] = 'disable'
    $policy['permissions']['defaultMode'] = 'default'
    $policy['permissions']['blockReadsOutsideWorkingDirectories'] = $true
    $policy['permissions']['blockWritesOutsideWorkingDirectories'] = $true
    $json = ConvertTo-Json -InputObject $policy -Depth 50
    $unchanged = $false
    if (Test-Path -LiteralPath $codeFile -PathType Leaf) {
        $unchanged = ((Get-Content -LiteralPath $codeFile -Raw | ConvertFrom-Json | ConvertTo-Json -Depth 50) -eq (ConvertFrom-Json $json | ConvertTo-Json -Depth 50))
    }
    if ($unchanged) { LogInfo "Code managed settings already compliant: $codeFile" }
    elseif ($PSCmdlet.ShouldProcess($codeFile, 'Back up and update Claude Code managed settings')) {
        EnsureDirectory -Path $backupRoot
        EnsureDirectory -Path $codeDirectory
        if (Test-Path -LiteralPath $codeFile -PathType Leaf) {
            $stamp = Get-Date -Format 'yyyyMMdd-HHmmss-fff'
            $backup = Join-Path $backupRoot "ClaudeCode-managed-settings-$stamp.json"
            Copy-Item -LiteralPath $codeFile -Destination $backup -ErrorAction Stop
            LogInfo "Backed up Code policy: $backup"
        }
        $temporary = Join-Path $codeDirectory ([IO.Path]::GetRandomFileName())
        try {
            [IO.File]::WriteAllText($temporary, $json + [Environment]::NewLine, (New-Object System.Text.UTF8Encoding($false)))
            Move-Item -LiteralPath $temporary -Destination $codeFile -Force -ErrorAction Stop
        }
        finally { if (Test-Path -LiteralPath $temporary) { Remove-Item -LiteralPath $temporary -Force -ErrorAction SilentlyContinue } }
        LogInfo "Updated Code managed settings: $codeFile"
    }
    LogWarning 'Desktop telemetry switches for third-party inference are intentionally excluded: not established for standard Desktop.'
    LogWarning 'Microsoft Store auto-update and network egress are not controlled by this script.'
    LogInfo 'Configuration complete. Restart Claude Desktop and Claude Code, then verify effective policies.'
}
catch {
    LogError "Claude policy configuration failed: $($_.Exception.Message)"
    LogException 'Claude machine policy' -ErrorRecord $_
    $exitCode = 1
}
finally { LogInfo "Exit code: $exitCode" }
exit $exitCode
