#Requires -Version 5.1
<#
.SYNOPSIS
    Write the folder tree of a path to a Markdown file.

.DESCRIPTION
    Runs 'tree /A' on -TreePath and writes the output in a code fence to -OutputFile.

.PARAMETER TreePath
    Folder to list. Default: C:\Dev.

.PARAMETER OutputFile
    Markdown file to write. Default: structure.md beside this script.

.PARAMETER Quiet
    Suppress LogInfo console output (still logged). Warnings and errors display.

.EXAMPLE
    .\create-tree-markdown.ps1
    .\create-tree-markdown.ps1 -TreePath F:\Dev -WhatIf

.NOTES
    Version:        2.1.0
    Author:         CShawky
    Created:        Unknown
    Last Modified:  2026-12-28
    Changes:        2.1.0 Standard header and include 1.2.0 (replaces common.ps1).
                          ASCII tree characters.
    Test script:    None yet
#>

[CmdletBinding(SupportsShouldProcess)]
param(
    [string]$TreePath = 'C:\Dev',
    [string]$OutputFile,
    [switch]$Quiet
)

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

#-------------------------------------------------------------------------------
# Script Configuration & Globals
#-------------------------------------------------------------------------------
$scriptName = Split-Path -Path $PSCommandPath -Leaf
$exitCode = 0
if (-not $OutputFile) { $OutputFile = Join-Path $PSScriptRoot 'structure.md' }

#-------------------------------------------------------------------------------
# Main Script Logic
#-------------------------------------------------------------------------------
try {
    LogInfo "=== Starting $scriptName ===" -ForegroundColor Cyan

    if (-not (Test-Path -LiteralPath $TreePath)) { throw "Tree path not found: $TreePath" }
    if (-not (Test-CommandAvailable -Name 'tree')) { throw "'tree' command not found on PATH." }

    if ($PSCmdlet.ShouldProcess($OutputFile, "Write tree of $TreePath")) {
        $content = @('```text') + @(tree $TreePath /A) + @('```')
        Set-Content -LiteralPath $OutputFile -Value $content -Encoding UTF8
        LogInfo "Wrote: $OutputFile" -ForegroundColor Green
    }

    LogInfo "=== Completed Successfully ===" -ForegroundColor Green
}
catch {
    LogError "An error occurred: $($_.Exception.Message)"
    LogException $scriptName -ErrorRecord $_
    $exitCode = 1
}
finally {
    LogInfo "Exiting with code: $exitCode"
    exit $exitCode
}

#-------------------------------------------------------------------------------
# End of Script
#-------------------------------------------------------------------------------
