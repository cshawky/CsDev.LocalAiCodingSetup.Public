#Requires -Version 5.1
<#
.SYNOPSIS
    Functional tests for Markdown-to-PDF-v1.1.0.ps1.
.DESCRIPTION
    Loads the standard master include. Runs the converter as a child process against small
    Markdown fixtures in a unique scratch folder under <CsDev_Base>\Temp\Test-Markdown-to-PDF.
    No files outside the scratch folder are changed.

    Offline tests (argument validation, -WhatIf, missing browser) need no browser or network.
    Conversion tests print real PDFs with Edge or Chrome and need access to cdn.jsdelivr.net;
    use -SkipNetworkTests to run only the offline tests.

    Checks: PDF created and replaced, diagrams stay on portrait pages, -WideScale forces a
    landscape page, elk layout and a broken diagram still produce a PDF, script-breaking
    Markdown, -WhatIf changes nothing, bad arguments exit non-zero.

    PASS lines honour -Quiet. FAIL lines and the summary always display.
    Exit code 0 = all passed; 1 = failure or setup error.
.PARAMETER Quiet
    Suppress routine PASS lines on the console.
.PARAMETER KeepScratch
    Keep this run's scratch folder (fixtures and PDFs) for inspection.
.PARAMETER SkipNetworkTests
    Run only the tests that need no browser or network.
.PARAMETER ScriptUnderTest
    Converter to test. Default: Markdown-to-PDF.ps1, else Markdown-to-PDF-v1.1.0.ps1, beside this script.
.PARAMETER Browser
    Browser path passed to the converter (-Browser). Default: the converter's own search.
.NOTES
    Version:        1.0.0
    Author:         CShawky
    Created:        2026-11-30
    Last Modified:  2026-11-30
    Requires Windows PowerShell 5.1+ and the master include.
#>
[CmdletBinding()]
param(
    [switch]$Quiet,
    [switch]$KeepScratch,
    [switch]$SkipNetworkTests,
    [string]$ScriptUnderTest,
    [string]$Browser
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

#region Test framework
$script:PassCount = 0
$script:FailCount = 0
$script:Failures = New-Object 'System.Collections.Generic.List[string]'
function Assert-Check {
    param([Parameter(Mandatory=$true)][string]$Name,
          [Parameter(Mandatory=$true)][bool]$Condition, [string]$Detail='')
    if ($Condition) {
        $script:PassCount++
        LogInfo "PASS  $Name" -ForegroundColor Green -Quiet:$Quiet
    }
    else {
        $script:FailCount++
        $script:Failures.Add($Name)
        if ($Detail) { $Name += "  ($Detail)" }
        LogError "FAIL  $Name"
    }
}
function Test-Case {
    param([string]$Name, [scriptblock]$Body)
    try {
        & $Body
        Assert-Check $Name $true
    }
    catch {
        Assert-Check $Name $false $_.Exception.Message
        LogException $Name -ErrorRecord $_
    }
}
function Require-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw $Message }
}
#endregion

#region Helpers
$utf8NoBom = New-Object System.Text.UTF8Encoding($false)
$latin1    = [Text.Encoding]::GetEncoding(28591)
$inv       = [Globalization.CultureInfo]::InvariantCulture

function New-Fixture {
    param([string]$Name, [string]$Content)
    $file = Join-Path $testDir $Name
    [IO.File]::WriteAllText($file, $Content, $utf8NoBom)
    return $file
}

# Run the converter in a child PowerShell; returns exit code and all output
function Invoke-Converter {
    param([string[]]$Arguments, [switch]$NoBrowserArg)
    $argList = @('-NoProfile', '-ExecutionPolicy', 'Bypass', '-File', $ScriptUnderTest) + $Arguments
    if ($Browser -and -not $NoBrowserArg) { $argList += @('-Browser', $Browser) }
    $output = @(& $psExe @argList 2>&1)
    [pscustomobject]@{ ExitCode = $LASTEXITCODE; Output = ($output -join "`n") }
}

# Header, page count and landscape page count of a PDF
function Get-PdfFacts {
    param([string]$File)
    $s = $latin1.GetString([IO.File]::ReadAllBytes($File))
    $landscape = 0
    foreach ($m in [regex]::Matches($s, '/MediaBox\s*\[\s*0\s+0\s+([\d.]+)\s+([\d.]+)\s*\]')) {
        if ([double]::Parse($m.Groups[1].Value, $inv) -gt [double]::Parse($m.Groups[2].Value, $inv)) { $landscape++ }
    }
    [pscustomobject]@{
        Header    = $s.Substring(0, [Math]::Min(5, $s.Length))
        Pages     = [regex]::Matches($s, '/Type\s*/Page(?![A-Za-z])').Count
        Landscape = $landscape
    }
}
#endregion

#region Fixtures
$mdPlain = @'
# Plain document

A paragraph with `code`, a [link](https://example.com) and a list:

- one
- two

| A | B |
|---|---|
| 1 | 2 |
'@

$mdSmallDiagram = @'
# Small diagram

```mermaid
---
config:
  layout: dagre
---
flowchart LR
    A[Start] --> B[Middle] --> C[End]
```

After the diagram.
'@

$mdWideDiagram = @'
# Wide diagram

```mermaid
---
config:
  layout: dagre
---
flowchart LR
    A[Corporate Development Workstation] --> B[Isolated Agent Virtual Machine] --> C[Visual Studio and OpenCode] --> D[OmniRoute and Approved Models] --> E[Microsoft Graph Service] --> F[Microsoft 365 Developer Tenant]
```
'@

$mdElk = @'
# Elk layout

```mermaid
---
config:
  layout: elk
---
flowchart LR
    A[Alpha] --> B[Beta]
    A --> C[Gamma]
    B --> D[Delta]
    C --> D
```
'@

$mdBroken = @'
# Broken diagram

```mermaid
flowchart LR
    A[Broken --> ]]]
```

Text after the broken diagram.
'@

$mdRawHtml = @'
# Script-breaking text

Text with </script> and <!-- an unclosed comment start and "quotes".

```mermaid
flowchart LR
    A --> B
```
'@
#endregion

$token    = [guid]::NewGuid().ToString('N')
$testRoot = Join-Path $CsDev_Base 'Temp\Test-Markdown-to-PDF'
$testDir  = Join-Path $testRoot $token
$psExe    = (Get-Process -Id $PID).Path

try {
    #--- Setup ---
    if (-not $ScriptUnderTest) {
        $here = Split-Path -Parent $PSCommandPath
        foreach ($name in 'Markdown-to-PDF.ps1', 'Markdown-to-PDF-v1.1.0.ps1') {
            $candidate = Join-Path $here $name
            if (Test-Path -LiteralPath $candidate) { $ScriptUnderTest = $candidate; break }
        }
    }
    if (-not $ScriptUnderTest -or -not (Test-Path -LiteralPath $ScriptUnderTest)) { throw 'Converter script not found; use -ScriptUnderTest.' }
    LogInfo "Script under test: $ScriptUnderTest"
    [void][IO.Directory]::CreateDirectory($testDir)
    LogInfo "Scratch folder: $testDir"

    #--- Offline tests: no browser, no network ---
    LogInfo '=== Offline tests ===' -ForegroundColor Cyan

    Test-Case 'Missing Markdown file exits 1' {
        $r = Invoke-Converter @((Join-Path $testDir 'nothing.md'))
        Require-True ($r.ExitCode -eq 1) "Exit code $($r.ExitCode)."
        Require-True ($r.Output -match 'not found') 'No "not found" message.'
    }

    Test-Case 'Empty Markdown file exits 1' {
        $empty = New-Fixture 'empty.md' ''
        $r = Invoke-Converter @($empty)
        Require-True ($r.ExitCode -eq 1) "Exit code $($r.ExitCode)."
    }

    Test-Case 'OutFile equal to the Markdown file is refused' {
        $md = New-Fixture 'same.md' $mdPlain
        $r = Invoke-Converter @($md, '-OutFile', $md)
        Require-True ($r.ExitCode -eq 1) "Exit code $($r.ExitCode)."
        Require-True ((Get-Content -LiteralPath $md -Raw) -match 'Plain document') 'Markdown file was changed.'
    }

    Test-Case 'Missing browser exits 1' {
        $md  = New-Fixture 'nobrowser.md' $mdPlain
        $r = Invoke-Converter @($md, '-Browser', (Join-Path $testDir 'no-such-browser.exe')) -NoBrowserArg
        Require-True ($r.ExitCode -eq 1) "Exit code $($r.ExitCode)."
        Require-True (-not (Test-Path -LiteralPath (Join-Path $testDir 'nobrowser.pdf'))) 'PDF was created.'
    }

    Test-Case 'WideScale outside 0.2 to 1.0 is rejected' {
        $md = New-Fixture 'badscale.md' $mdPlain
        $r = Invoke-Converter @($md, '-WideScale', '5')
        Require-True ($r.ExitCode -ne 0) 'Exit code 0.'
    }

    Test-Case '-WhatIf changes nothing (existing PDF kept, none created)' {
        $md    = New-Fixture 'whatif.md' $mdPlain
        $stale = Join-Path $testDir 'whatif-stale.pdf'
        [IO.File]::WriteAllText($stale, 'STALE', $utf8NoBom)
        $r = Invoke-Converter @($md, '-OutFile', $stale, '-WhatIf')
        Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode)."
        Require-True ((Get-Content -LiteralPath $stale -Raw) -eq 'STALE') 'Existing PDF was changed.'
        $none = Join-Path $testDir 'whatif.pdf'
        $r = Invoke-Converter @($md, '-WhatIf')
        Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode)."
        Require-True (-not (Test-Path -LiteralPath $none)) 'PDF was created.'
    }

    #--- Conversion tests: real browser, internet ---
    if ($SkipNetworkTests) {
        LogWarning 'Conversion tests skipped (-SkipNetworkTests).'
    }
    else {
        LogInfo '=== Conversion tests ===' -ForegroundColor Cyan

        Test-Case 'Plain Markdown converts to a PDF' {
            $md = New-Fixture 'plain.md' $mdPlain
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            $pdf = Get-PdfFacts (Join-Path $testDir 'plain.pdf')
            Require-True ($pdf.Header -eq '%PDF-') 'Not a PDF.'
            Require-True ($pdf.Pages -ge 1) 'No pages.'
        }

        Test-Case 'A stale PDF is replaced, not mistaken for the result' {
            $md  = New-Fixture 'stale.md' $mdPlain
            $out = Join-Path $testDir 'stale.pdf'
            [IO.File]::WriteAllText($out, 'STALE', $utf8NoBom)
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            Require-True ((Get-PdfFacts $out).Header -eq '%PDF-') 'Old file still there.'
        }

        Test-Case 'A small diagram stays inline on portrait pages' {
            $md = New-Fixture 'small.md' $mdSmallDiagram
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            $pdf = Get-PdfFacts (Join-Path $testDir 'small.pdf')
            Require-True ($pdf.Pages -eq 1) "Expected 1 page, got $($pdf.Pages)."
            Require-True ($pdf.Landscape -eq 0) 'Landscape page found.'
        }

        Test-Case 'A wide diagram gets a landscape page when -WideScale is 1.0' {
            $md = New-Fixture 'wide.md' $mdWideDiagram
            $r = Invoke-Converter @($md, '-WideScale', '1.0')
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            $pdf = Get-PdfFacts (Join-Path $testDir 'wide.pdf')
            Require-True ($pdf.Landscape -ge 1) 'No landscape page.'
        }

        Test-Case 'A wide diagram stays on portrait pages with a low -WideScale' {
            $md = New-Fixture 'wide-low.md' $mdWideDiagram
            $r = Invoke-Converter @($md, '-WideScale', '0.2')
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            $pdf = Get-PdfFacts (Join-Path $testDir 'wide-low.pdf')
            Require-True ($pdf.Landscape -eq 0) 'Landscape page found.'
        }

        Test-Case 'Elk layout converts (loaded on demand)' {
            $md = New-Fixture 'elk.md' $mdElk
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            Require-True ((Get-PdfFacts (Join-Path $testDir 'elk.pdf')).Pages -ge 1) 'No pages.'
        }

        Test-Case 'A broken diagram still produces a PDF' {
            $md = New-Fixture 'broken.md' $mdBroken
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            Require-True ((Get-PdfFacts (Join-Path $testDir 'broken.pdf')).Pages -ge 1) 'No pages.'
        }

        Test-Case 'Script-breaking Markdown still produces a PDF' {
            $md = New-Fixture 'rawhtml.md' $mdRawHtml
            $r = Invoke-Converter @($md)
            Require-True ($r.ExitCode -eq 0) "Exit code $($r.ExitCode). $($r.Output)"
            Require-True ((Get-PdfFacts (Join-Path $testDir 'rawhtml.pdf')).Pages -ge 1) 'No pages.'
        }
    }
}
catch {
    Assert-Check 'Test suite setup/execution' $false $_.Exception.Message
    LogException 'Test-Markdown-to-PDF failed' -ErrorRecord $_ -Show
}
finally {
    if ($KeepScratch) { LogWarning "Scratch retained: $testDir" }
    elseif ($testDir -and (Test-Path -LiteralPath $testDir)) {
        try { Remove-Item -LiteralPath $testDir -Recurse -Force -ErrorAction Stop }
        catch { Assert-Check 'Scratch cleanup' $false $_.Exception.Message }
    }
}

LogInfo '=== Summary ===' -ForegroundColor Cyan
LogInfo ('Passed: {0}   Failed: {1}' -f $script:PassCount, $script:FailCount)
foreach ($failure in $script:Failures) { LogError "  FAILED: $failure" }
$scriptLeaf = Split-Path -Path $PSCommandPath -Leaf
if ($script:FailCount -gt 0) {
    LogError "$scriptLeaf finished with $($script:FailCount) failure(s). Log: $Logfile"
    exit 1
}
LogInfo "$scriptLeaf finished: all checks passed. Log: $Logfile" -ForegroundColor Green
exit 0
