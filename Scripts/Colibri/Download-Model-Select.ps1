<#
.SYNOPSIS
    Interactively downloads a HuggingFace model to a selected local drive.

.DESCRIPTION
    Loads model definitions from a .psd1 config file, lets the user pick a
    model and a target drive (defaulting to a drive that already holds the
    model, or the last-used drive), then runs 'hf download'. Persists
    LastDrive / SizeGB back to the config file after each run.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done (selection, target path, config writes) without
    creating directories, writing the config file, or downloading.

.PARAMETER ConfigFile
    Path to the model list .psd1 file. Defaults to Download-Model-Config.psd1
    alongside this script.

.EXAMPLE
    .\Download-Model-Select.ps1
    .\Download-Model-Select.ps1 -Quiet
    .\Download-Model-Select.ps1 -WhatIf

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        unknown
    Last Modified:  2026-10-05
    Changes:        Converted to standard template: multi-path common.ps1
                     include, try/catch/finally with $exitCode, WhatIf support
                     around directory creation, config writes and download.

#>

[CmdletBinding()]
param(
    [switch]$Quiet,
    [switch]$WhatIf,
    [string]$ConfigFile = (Join-Path $PSScriptRoot "Download-Model-Config.psd1")
)

#region MANAGED: Managed-Include-CsLib.All-Modules.ps1
#<codesnippet id="CsLib.All-Modules">
###############################################################################
# Standard Script Library Include Version 1.1.0
    $includeLoaded = $false    
    $includePath = Join-Path $env:CSDEV_INCLUDE "CsLib.All-Modules.ps1"
    if (Test-Path -LiteralPath $includePath) {
        . $includePath
        LogInfo "Loaded: $includePath" -ForegroundColor Green
        $includeLoaded = $true
    }
    if (-not $includeLoaded) {
        Write-Error "CsLib.All-Modules.ps1 not found. Searched:`n$includePath"
        exit 1
    }
    LogPaths
###############################################################################
#</codesnippet>
#endregion MANAGED: Managed-Include-CsLib.All-Modules.ps1

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path $MyInvocation.MyCommand.Definition -Leaf
$exitCode = 0

if ($Quiet) { $ProgressPreference = 'SilentlyContinue' }

# -------------------------------------------------------------------------------
# Rewrites Download-Model-Config.psd1 from the in-memory $Models array. Used to
# persist LastDrive / SizeGB after a selection / download. Regenerates the
# whole file so format stays consistent; per-entry comments beyond the header
# are not preserved.
# -------------------------------------------------------------------------------
function Save-ModelsConfig {
    param(
        [Parameter(Mandatory)][string]$Path,
        [Parameter(Mandatory)][array]$Models
    )
    if ($WhatIf) {
        LogMessage "[WhatIf] Would write updated config to: $Path"
        return
    }
    $sb = New-Object System.Text.StringBuilder
    [void]$sb.AppendLine('@{')
    [void]$sb.AppendLine('    # Add more models by appending entries here -- no script changes needed.')
    [void]$sb.AppendLine('    # ModelName    : required, HuggingFace repo id ("org/model")')
    [void]$sb.AppendLine('    # PostDownload : optional, a command template to display after download.')
    [void]$sb.AppendLine('    #                Tokens $ModelPath, $BasePath, $CalibriTools are substituted.')
    [void]$sb.AppendLine('    # LastDrive    : auto-updated by Download-Model-Select.ps1 with the drive')
    [void]$sb.AppendLine('    #                letter last used as the target for this model.')
    [void]$sb.AppendLine('    # SizeGB       : auto-updated by Download-Model-Select.ps1 with the disk')
    [void]$sb.AppendLine('    #                space (GB) used by the downloaded model folder.')
    [void]$sb.AppendLine('    Models = @(')
    foreach ($m in $Models) {
        [void]$sb.AppendLine('        @{')
        [void]$sb.AppendLine("            ModelName    = ""$($m.ModelName)""")
        if ($m.PostDownload) {
            $escaped = $m.PostDownload -replace "'", "''"
            [void]$sb.AppendLine("            PostDownload = '$escaped'")
        }
        if ($m.LastDrive) {
            [void]$sb.AppendLine("            LastDrive    = ""$($m.LastDrive)""")
        }
        if ($m.SizeGB) {
            [void]$sb.AppendLine("            SizeGB       = $($m.SizeGB)")
        }
        [void]$sb.AppendLine('        }')
    }
    [void]$sb.AppendLine('    )')
    [void]$sb.AppendLine('}')
    Set-Content -Path $Path -Value $sb.ToString() -Encoding UTF8
}

# -------------------------------------------------------------------------------
# Sums file sizes recursively under $Path and returns GB, rounded to 2 places.
# Returns 0 if the path does not exist.
# -------------------------------------------------------------------------------
function Get-FolderSizeGB {
    param([Parameter(Mandatory)][string]$Path)
    if (-not (Test-Path -LiteralPath $Path)) { return 0 }
    $bytes = (Get-ChildItem -LiteralPath $Path -Recurse -File -Force -ErrorAction SilentlyContinue |
        Measure-Object -Property Length -Sum).Sum
    if (-not $bytes) { $bytes = 0 }
    return [math]::Round($bytes / 1GB, 2)
}

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogMessage "=== Pre-flight Checks ===" -ForegroundColor Cyan
LogPaths

if (-not (Test-Path $ConfigFile)) {
    LogError "Missing model config file: $ConfigFile"
    Pause("Press ENTER to exit...")
    exit 1
}

LogMessage "Loading model config: $ConfigFile"
$Config = Import-PowerShellDataFile -Path $ConfigFile
$Models = $Config.Models
if (-not $Models -or $Models.Count -eq 0) {
    LogError "No models defined in $ConfigFile"
    Pause("Press ENTER to exit...")
    exit 1
}

LogMessage "Checking for 'hf' command..."
$HfAvailable = Test-CommandAvailable -Name "hf"
if (-not $HfAvailable) {
    LogError "'hf' command not found on PATH. Install huggingface_hub CLI or activate the correct environment."
}

LogMessage "Checking for 'conda' command..."
$CondaAvailable = Test-CommandAvailable -Name "conda"
if (-not $CondaAvailable) {
    LogWarning "'conda' not found on PATH -- skipping environment activation."
}

LogMessage "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogMessage "=== Starting $scriptName ===" -ForegroundColor Cyan

    # -------------------------------------------------------------------------
    # 1. Select model
    # -------------------------------------------------------------------------
    LogMessage "Available models:"
    for ($i = 0; $i -lt $Models.Count; $i++) {
        $notes = @()
        if ($Models[$i].LastDrive) { $notes += "last used: $($Models[$i].LastDrive):" }
        if ($Models[$i].SizeGB)    { $notes += "recorded size: $($Models[$i].SizeGB) GB" }
        $noteText = if ($notes.Count -gt 0) { "  ($($notes -join ', '))" } else { "" }
        LogMessage ("  [{0}] {1}{2}" -f ($i + 1), $Models[$i].ModelName, $noteText)
    }
    $idxOk = $false
    do {
        $sel = Read-Host "Select a model number (1-$($Models.Count))"
        $parsed = 0
        $idxOk = [int]::TryParse($sel, [ref]$parsed) -and $parsed -ge 1 -and $parsed -le $Models.Count
        if (-not $idxOk) { LogWarning "Invalid selection: $sel" }
    } while (-not $idxOk)
    $Selected = $Models[$parsed - 1]
    $ModelName = $Selected.ModelName
    $ModelFolder = $ModelName.Split('/')[-1]

    # -------------------------------------------------------------------------
    # 2. Check available drives, which already have this model, and its size
    # -------------------------------------------------------------------------
    LogMessage "Checking available drives..."
    $Drives = Get-PSDrive -PSProvider FileSystem | Where-Object { $null -ne $_.Free } | Sort-Object Name
    if (-not $Drives) {
        LogError "No filesystem drives found."
        Pause("Press ENTER to exit...")
        exit 1
    }

    LogMessage "Checking drives for existing copy of '$ModelFolder'..."
    $ExistingDrive = $null
    $ExistingSizeGB = $null
    $DriveInfo = foreach ($d in $Drives) {
        $candidatePath = "$($d.Name):\Dev\Models\HuggingFace\$ModelFolder"
        $exists = Test-Path -LiteralPath $candidatePath
        $sizeGB = $null
        if ($exists) {
            LogMessage "Found existing model data on $($d.Name): -- calculating size..."
            $sizeGB = Get-FolderSizeGB -Path $candidatePath
            if (-not $ExistingDrive) {
                $ExistingDrive = $d.Name
                $ExistingSizeGB = $sizeGB
            }
        }
        [PSCustomObject]@{
            Drive  = $d.Name
            FreeGB = [math]::Round($d.Free / 1GB, 2)
            UsedGB = [math]::Round($d.Used / 1GB, 2)
            Exists = $exists
            SizeGB = $sizeGB
        }
    }

    # Default priority: drive that already has the model data > last drive used
    # for this model (if still a valid drive) > no default.
    if ($ExistingDrive) {
        $DefaultDrive = $ExistingDrive
    } elseif ($Selected.LastDrive -and ($Drives.Name -contains $Selected.LastDrive)) {
        $DefaultDrive = $Selected.LastDrive
    } else {
        $DefaultDrive = $null
    }

    LogMessage "Available drives:"
    foreach ($info in $DriveInfo) {
        $note = ""
        if ($info.Exists) { $note = "  <-- existing model data found ($($info.SizeGB) GB)" }
        elseif ($info.Drive -eq $DefaultDrive) { $note = "  <-- last used" }
        LogMessage ("  {0}:  Free {1} GB / Used {2} GB{3}" -f $info.Drive, $info.FreeGB, $info.UsedGB, $note)
    }

    if ($ExistingDrive -and ($Selected.SizeGB -ne $ExistingSizeGB)) {
        $Selected.SizeGB = $ExistingSizeGB
        try {
            Save-ModelsConfig -Path $ConfigFile -Models $Models
            LogMessage "Recorded current on-disk size ($ExistingSizeGB GB) for $ModelName in $ConfigFile"
        } catch {
            LogWarning "Could not update $ConfigFile with SizeGB: $($_.Exception.Message)"
        }
    }

    $driveMatch = $null
    do {
        if ($DefaultDrive) {
            $promptText = "Select target drive letter [$DefaultDrive]"
        } else {
            $promptText = "Select target drive letter"
        }
        $driveInput = (Read-Host $promptText).Trim()
        if ([string]::IsNullOrEmpty($driveInput) -and $DefaultDrive) {
            $driveSel = $DefaultDrive
        } else {
            $driveSel = $driveInput.TrimEnd(':').ToUpper()
        }
        $driveMatch = $Drives | Where-Object { $_.Name -eq $driveSel }
        if (-not $driveMatch) { LogWarning "Invalid drive: $driveSel" }
    } while (-not $driveMatch)

    $ModelPath = "${driveSel}:\Dev\Models\HuggingFace\$ModelFolder"
    $freeGB = [math]::Round($driveMatch.Free / 1GB, 2)

    if (Test-Path $ModelPath) {
        LogWarning "Target path already exists and may contain partial/previous data: $ModelPath"
    }

    # -------------------------------------------------------------------------
    # 3. Confirm before download
    # -------------------------------------------------------------------------
    LogMessage "--------------------------------------------------------------------------"
    LogMessage "Model:        $ModelName"
    LogMessage "Target Path:  $ModelPath"
    LogMessage "Target Drive: ${driveSel}: (Free: $freeGB GB)"
    if (Test-Path $ModelPath) {
        LogMessage "Current Size: $(Get-FolderSizeGB -Path $ModelPath) GB"
    }
    LogMessage "--------------------------------------------------------------------------"

    if (-not $HfAvailable) {
        LogError "Cannot proceed: 'hf' command is required and was not found."
        Pause("Press ENTER to exit...")
        exit 1
    }

    if ($WhatIf) {
        LogMessage "[WhatIf] Would download '$ModelName' to '$ModelPath' and update '$ConfigFile'"
        LogMessage "=== Script Completed Successfully (WhatIf) ===" -ForegroundColor Green
    }
    else {
        $confirm = Read-Host "Proceed with download? (Y/N)"
        if ($confirm -notmatch '^[Yy]') {
            LogMessage "Download cancelled by user."
            Pause("Press ENTER to exit...")
            exit 0
        }

        # Persist the chosen drive as this model's LastDrive for next time.
        if ($Selected.LastDrive -ne $driveSel) {
            $Selected.LastDrive = $driveSel
            try {
                Save-ModelsConfig -Path $ConfigFile -Models $Models
                LogMessage "Recorded '$driveSel' as the last-used drive for $ModelName in $ConfigFile"
            } catch {
                LogWarning "Could not update $ConfigFile with LastDrive: $($_.Exception.Message)"
            }
        }

        # -------------------------------------------------------------------
        # 4. Download
        # -------------------------------------------------------------------
        if ($CondaAvailable) {
            LogMessage "Activating colibri environment..."
            conda activate colibri
        }

        $ErrorActionPreference = "Stop"

        # hf_transfer is deprecated as of huggingface_hub 1.x -- Xet is the
        # current accelerated transfer path. HF_HUB_ENABLE_HF_TRANSFER is now
        # a no-op.
        $env:HF_XET_HIGH_PERFORMANCE = "1"

        EnsureDirectory -Path $ModelPath

        LogMessage "Downloading $ModelName ..."

        # Run with stderr redirected to stdout, piped to Out-Default to
        # prevent PowerShell exceptions.
        $local:ErrorActionPreference = 'SilentlyContinue'
        & hf download "$ModelName" --local-dir "$ModelPath"

        if ($LASTEXITCODE -ne 0) {
            LogError "hf download exited with code $LASTEXITCODE -- check output above."
        } else {
            LogMessage "Download complete." -ForegroundColor Green
        }

        # ---------------------------------------------------------------
        # 5. Recalculate disk space used and record it in the config file
        # ---------------------------------------------------------------
        LogMessage "Calculating disk space used by $ModelFolder ..."
        $FinalSizeGB = Get-FolderSizeGB -Path $ModelPath
        LogMessage "Disk space used: $FinalSizeGB GB"

        if ($Selected.SizeGB -ne $FinalSizeGB) {
            $Selected.SizeGB = $FinalSizeGB
            try {
                Save-ModelsConfig -Path $ConfigFile -Models $Models
                LogMessage "Recorded size ($FinalSizeGB GB) for $ModelName in $ConfigFile"
            } catch {
                LogWarning "Could not update $ConfigFile with SizeGB: $($_.Exception.Message)"
            }
        }

        # ---------------------------------------------------------------
        # 6. Optional post-download step (displayed only)
        # ---------------------------------------------------------------
        if ($Selected.PostDownload) {
            $postCmd = $Selected.PostDownload `
                -replace '\$ModelPath', $ModelPath `
                -replace '\$BasePath', $BasePath `
                -replace '\$CalibriTools', $CalibriTools
            LogMessage "Post-download step (run manually):"
            LogMessage $postCmd
        }

        LogMessage "=== Script Completed Successfully ===" -ForegroundColor Green
    }
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    Pause("Press ENTER to exit...")
    LogMessage "Exiting with code: $exitCode" -ForegroundColor Yellow
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
