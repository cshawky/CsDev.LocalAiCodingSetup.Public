#Requires -Version 5.1
<#
.SYNOPSIS
    Reusable Windows process discovery and controlled-stop helpers for CsLib.
.DESCRIPTION
    Finds processes by executable path roots, displays process details, asks the
    user before termination, stops only the selected process identities, and
    verifies that they have exited. No process is stopped merely by loading this file.
.NOTES
    Version: 1.0.0
    Author: CShawky
    Last Modified: 2026-11-01
    Windows PowerShell 5.1 compatible. Requires CsLib logging functions.
#>

function Get-CsProcessByExecutableRoot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][string[]]$PathRoot,
        [switch]$Quiet
    )

    $roots = New-Object 'System.Collections.Generic.List[string]'
    foreach ($root in $PathRoot) {
        if ([string]::IsNullOrWhiteSpace($root)) { continue }
        $normalised = [IO.Path]::GetFullPath([Environment]::ExpandEnvironmentVariables($root)).TrimEnd('\')
        if (-not $roots.Contains($normalised)) { $roots.Add($normalised) }
    }
    if (-not $roots.Count) { throw 'At least one non-empty executable path root is required.' }

    $matches = @(
        Get-CimInstance Win32_Process -ErrorAction Stop |
            Where-Object {
                if ([string]::IsNullOrWhiteSpace($_.ExecutablePath)) { return $false }
                $path = [IO.Path]::GetFullPath($_.ExecutablePath)
                foreach ($root in $roots) {
                    if ($path -ieq $root -or
                        $path.StartsWith($root + '\', [StringComparison]::OrdinalIgnoreCase)) {
                        return $true
                    }
                }
                return $false
            } |
            ForEach-Object {
                [pscustomobject]@{
                    ProcessId       = [uint32]$_.ProcessId
                    ParentProcessId = [uint32]$_.ParentProcessId
                    Name            = [string]$_.Name
                    ExecutablePath  = [string]$_.ExecutablePath
                    CommandLine     = [string]$_.CommandLine
                    CreationDate    = $_.CreationDate
                }
            } |
            Sort-Object ProcessId
    )
    return $matches
}

function Write-CsProcessList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][object[]]$Process,
        [switch]$Quiet
    )

    foreach ($item in $Process) {
        LogWarning ('Active process: PID {0}; Parent {1}; {2}; {3}' -f
            $item.ProcessId, $item.ParentProcessId, $item.Name, $item.ExecutablePath) -Quiet:$Quiet
        if (-not [string]::IsNullOrWhiteSpace($item.CommandLine)) {
            LogInfo ('  Command: ' + $item.CommandLine) -Quiet:$Quiet
        }
    }
}

function Confirm-CsProcessStop {
    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory=$true)][object[]]$Process,
        [string]$Prompt = 'Stop the listed processes so the operation can continue? [y/N]'
    )

    if (-not $Process.Count) { return $true }
    $answer = (Read-Host $Prompt).Trim()
    return ($answer -imatch '^(y|yes)$')
}

function Stop-CsProcessList {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][object[]]$Process,
        [ValidateRange(1,120)][int]$TimeoutSeconds = 15,
        [switch]$Quiet
    )

    $selected = @($Process | Where-Object { $_ -and $_.ProcessId } | Sort-Object ProcessId -Unique)
    if (-not $selected.Count) { return }
    if (@($selected | Where-Object { $_.ProcessId -eq $PID }).Count) {
        throw 'Refusing to stop the current PowerShell process.'
    }

    # Stop children before parents when both are selected.
    $ordered = @($selected | Sort-Object @{ Expression = {
        $depth = 0
        $parent = $_.ParentProcessId
        $seen = @{}
        while ($parent -and -not $seen.ContainsKey($parent)) {
            $seen[$parent] = $true
            $found = @($selected | Where-Object { $_.ProcessId -eq $parent })
            if (-not $found.Count) { break }
            $depth++
            $parent = $found[0].ParentProcessId
        }
        -$depth
    }}, ProcessId)

    foreach ($item in $ordered) {
        $current = @(Get-CimInstance Win32_Process -Filter "ProcessId = $($item.ProcessId)" -ErrorAction Stop)
        if (-not $current.Count) {
            LogInfo "Process already exited: PID $($item.ProcessId)" -Quiet:$Quiet
            continue
        }
        # Guard against PID reuse between discovery and termination.
        if ($current[0].ExecutablePath -ine $item.ExecutablePath -or
            [string]$current[0].CreationDate -ne [string]$item.CreationDate) {
            throw "Process identity changed for PID $($item.ProcessId); refusing to stop it."
        }
        LogWarning "Stopping PID $($item.ProcessId): $($item.ExecutablePath)" -Quiet:$Quiet
        Stop-Process -Id $item.ProcessId -Force -ErrorAction Stop
    }

    $deadline = [DateTime]::UtcNow.AddSeconds($TimeoutSeconds)
    do {
        $remaining = @()
        foreach ($item in $selected) {
            $current = @(Get-CimInstance Win32_Process -Filter "ProcessId = $($item.ProcessId)" -ErrorAction Stop)
            if ($current.Count -and $current[0].ExecutablePath -ieq $item.ExecutablePath -and
                [string]$current[0].CreationDate -eq [string]$item.CreationDate) {
                $remaining += $item
            }
        }
        if (-not $remaining.Count) {
            LogInfo 'PASS  Selected processes stopped' -ForegroundColor Green -Quiet:$Quiet
            return
        }
        Start-Sleep -Milliseconds 250
    } while ([DateTime]::UtcNow -lt $deadline)

    throw "Processes did not exit within $TimeoutSeconds seconds: $($remaining.ProcessId -join ', ')"
}

function Request-CsProcessStopByExecutableRoot {
    [CmdletBinding()]
    param(
        [Parameter(Mandatory=$true)][string[]]$PathRoot,
        [ValidateRange(1,120)][int]$TimeoutSeconds = 15,
        [string]$Prompt = 'Stop the listed processes so the operation can continue? [y/N]',
        [switch]$Quiet
    )

    $running = @(Get-CsProcessByExecutableRoot -PathRoot $PathRoot -Quiet:$Quiet)
    if (-not $running.Count) {
        LogInfo 'PASS  No matching processes are running' -ForegroundColor Green -Quiet:$Quiet
        return
    }

    Write-CsProcessList -Process $running -Quiet:$Quiet
    if (-not (Confirm-CsProcessStop -Process $running -Prompt $Prompt)) {
        throw 'User declined to stop the listed processes.'
    }
    Stop-CsProcessList -Process $running -TimeoutSeconds $TimeoutSeconds -Quiet:$Quiet

    $remaining = @(Get-CsProcessByExecutableRoot -PathRoot $PathRoot -Quiet:$Quiet)
    if ($remaining.Count) {
        Write-CsProcessList -Process $remaining -Quiet:$Quiet
        throw 'Matching processes remain or restarted after termination.'
    }
}
