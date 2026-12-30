<#
.SYNOPSIS
    Primes Colibri's expert-usage cache with diverse prompts.

.DESCRIPTION
    Runs a batch of 'coli run' calls against a pool of topically diverse
    prompts so that MoE routing exercises a broad spread of experts for the
    chosen model, rather than only the routing path for one topic.

.PARAMETER Model
    One of: deepseek, glm, olmoe.

.PARAMETER Rounds
    Number of warmup rounds (default 1).

.PARAMETER Ngen
    Number of generations per round (default 32).

.PARAMETER Ram
    RAM (GB) to pass to coli run. Defaults to a per-model value if omitted.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show the prompts/settings that would be run without invoking 'coli run'.

.EXAMPLE
    .\warmup.ps1 -Model deepseek -Rounds 1 -Ngen 32
    .\warmup.ps1 -Model glm -Rounds 2 -Ngen 16 -Ram 24
    .\warmup.ps1 -Model olmoe -WhatIf

.NOTES
    Version:        2.0.0
    Author:         CShawky
    Created:        unknown
    Last Modified:  2026-10-05
    Changes:        Converted to standard template: common.ps1 include,
                     LogMessage/LogWarning/LogError output, Quiet/WhatIf
                     support, conda-env and model-path checks moved to
                     Pre-flight Checks.

#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true)]
    [ValidateSet("deepseek", "glm", "olmoe")]
    [string]$Model,

    [int]$Rounds = 1,
    [int]$Ngen = 32,
    [int]$Ram,

    [switch]$Quiet,
    [switch]$WhatIf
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

$ModelPaths = @{
    deepseek = "C:\Dev\Models\Colibri\DeepSeek-V4-Flash"
    glm      = "C:\Dev\Models\Colibri\GLM-5.2"
    olmoe    = "C:\Dev\Models\Colibri\OLMoE"
}
$DefaultRam = @{ deepseek = 22; glm = 24; olmoe = 8 }

# Deliberately diverse prompt domains so MoE routing exercises a broad
# spread of experts rather than just one topic's routing path.
$PromptPool = @(
    "Write a C# function that parses a TCP frame header.",
    "Explain the difference between async/await and Task.Run in C#.",
    "What causes a socket to enter TIME_WAIT state?",
    "Summarize how Modbus TCP framing works.",
    "Write a Python script to resume a truncated file download.",
    "Explain group-scaled int4 quantization in one paragraph.",
    "What is the capital of Australia?",
    "Describe how a mixture-of-experts model routes tokens.",
    "Write a PowerShell function to test if a port is open.",
    "Explain the tradeoffs of RAID1 mirroring vs RAID5.",
    "What's the difference between MSYS2 and WSL for Windows builds?",
    "Write a regex to match an IPv4 address.",
    "Explain what AVX-VNNI instructions accelerate.",
    "Describe a simple state machine for an industrial control loop.",
    "Write a short C function to compute CRC16.",
    "What are common causes of a Windows Smart App Control block?"
)

#-------------------------------------------------------------------------------
# Pre-flight Checks
#-------------------------------------------------------------------------------
LogMessage "=== Pre-flight Checks ===" -ForegroundColor Cyan
LogPaths

if ($env:CONDA_DEFAULT_ENV -ne "colibri") {
    LogError "colibri conda env is not active. Run: conda activate colibri"
    exit 1
}

$ModelPath = $ModelPaths[$Model]
if (-not (Test-Path $ModelPath)) {
    LogError "Model path not found: $ModelPath"
    exit 1
}
if (-not $Ram) { $Ram = $DefaultRam[$Model] }

if (-not (Test-CommandAvailable -Name "coli")) {
    LogError "'coli' command not found on PATH."
    exit 1
}

LogMessage "Pre-flight checks passed." -ForegroundColor Green

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogMessage "=== Starting $scriptName ===" -ForegroundColor Cyan

    $StartTime = Get-Date
    $Total = $Rounds * $Ngen
    $Count = 0

    LogMessage "Warmup starting: model=$Model ram=${Ram}GB rounds=$Rounds ngen=$Ngen (total $Total runs)"

    for ($r = 1; $r -le $Rounds; $r++) {
        LogMessage "--- Round $r of $Rounds ---"
        for ($i = 1; $i -le $Ngen; $i++) {
            $Count++
            $Prompt = $PromptPool[(Get-Random -Maximum $PromptPool.Count)]
            $Elapsed = (Get-Date) - $StartTime
            LogMessage "[$Count/$Total] ($($Elapsed.ToString('hh\:mm\:ss'))) $Prompt"

            if ($WhatIf) {
                LogMessage "[WhatIf] Would run: coli run --model $ModelPath --ram $Ram `"$Prompt`""
                continue
            }

            try {
                coli run --model $ModelPath --ram $Ram $Prompt | Out-Null
            }
            catch {
                LogWarning "Run $Count failed: $_"
            }
        }
    }

    $Elapsed = (Get-Date) - $StartTime
    LogMessage "Warmup complete: $Count runs in $($Elapsed.ToString('hh\:mm\:ss'))"
    LogMessage "Check for an updated .coli_usage file under the model or Colibri cache folder."
    LogMessage "=== Script Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $_"
    $exitCode = 1
}
finally {
    LogMessage "Exiting with code: $exitCode" -ForegroundColor Yellow
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
