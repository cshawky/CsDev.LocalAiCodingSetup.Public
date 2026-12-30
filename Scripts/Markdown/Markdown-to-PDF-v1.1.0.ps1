<#
.SYNOPSIS
    Convert a Markdown file (with Mermaid diagrams) to a styled A4 PDF.

.DESCRIPTION
    1. Wraps the Markdown in an HTML page with print styling.
    2. The page uses marked (Markdown -> HTML) and Mermaid (diagrams -> SVG), loaded from cdn.jsdelivr.net.
       The Mermaid elk layout (@mermaid-js/layout-elk) is loaded only when the Markdown asks for it
       (frontmatter "layout: elk"). The dagre layout is built into Mermaid.
    3. Microsoft Edge (or Chrome) prints the page to PDF in the background.

    Diagrams stay in the text flow on portrait pages. A diagram that would print too small
    (scale below -WideScale) gets its own landscape page.

    The PDF is saved next to the .md with the same name unless -OutFile is given. An existing PDF
    is replaced. Needs internet access to cdn.jsdelivr.net.

.PARAMETER Path
    Markdown file to convert.

.PARAMETER OutFile
    PDF to create. Default: the Markdown path with a .pdf extension.

.PARAMETER Browser
    Path to msedge.exe or chrome.exe. Default: search the standard Edge and Chrome locations.

.PARAMETER WideScale
    Diagrams whose printed scale on a portrait page would be below this value get a landscape page.
    1.0 = natural size, 0.5 = about 6pt text. Lower = fewer landscape pages. Default 0.45.

.PARAMETER Quiet
    Suppress non-error output. LogWarning and LogError still display.

.PARAMETER WhatIf
    Show what would be done without making changes.

.EXAMPLE
    .\Markdown-to-PDF-v1.1.0.ps1 C:\Dev\Temp\DevEnv-v0.1.md
    .\Markdown-to-PDF-v1.1.0.ps1 C:\Dev\Temp\DevEnv-v0.1.md -OutFile C:\Dev\Temp\Out.pdf -WideScale 0.5
    .\Markdown-to-PDF-v1.1.0.ps1 C:\Dev\Temp\DevEnv-v0.1.md -WhatIf

.NOTES
    Version:        1.1.0
    Author:         Toby
    Created:        2026-11-30
    Modified By:    Chris (Sonnet 5.5)
    Last Modified:  2026-11-30
    Changes:
            1.1.0   Landscape page only for diagrams that would print below -WideScale (was: any
                    diagram wider than 2.2:1, which isolated every LR flowchart on its own page).
                    Mermaid elk layout supported (loaded on demand). Blockquote, table, list and
                    pagination CSS. Library include, Log* functions, pre-flight checks, -Quiet,
                    -WhatIf, -Browser. Existing PDF removed before printing (no stale result).
                    Script/CDN errors and elk load failure shown in the PDF.
            1.0.0   Initial release for evaluation
#>

[CmdletBinding()]
param(
    [Parameter(Mandatory = $true, Position = 0)][string]$Path,
    [string]$OutFile,
    [string]$Browser,
    [ValidateRange(0.2, 1.0)][double]$WideScale = 0.45,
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
$ErrorActionPreference = 'Stop'
$scriptName = Split-Path -Leaf $PSCommandPath
$exitCode   = 0
$tmpDir     = $null

if ($Quiet) { $ProgressPreference = 'SilentlyContinue' }

# Info message that honours -Quiet (log file only when quiet)
function Say([string]$Message) { LogInfo $Message -Quiet:$Quiet }

function Test-HostReachable([string]$HostName, [int]$Port = 443, [int]$TimeoutMs = 5000) {
    $client = [Net.Sockets.TcpClient]::new()
    try   { return $client.ConnectAsync($HostName, $Port).Wait($TimeoutMs) }
    catch { return $false }
    finally { $client.Dispose() }
}

function Get-PdfPageCount([string]$File) {
    try {
        $s = [Text.Encoding]::GetEncoding(28591).GetString([IO.File]::ReadAllBytes($File))
        return [regex]::Matches($s, '/Type\s*/Page(?![A-Za-z])').Count
    }
    catch { return 0 }
}

# ---- Page template (edit the CSS here to change fonts, colours, margins) ----
$html = @'
<!doctype html><html><head><meta charset="utf-8"><title>__TITLE__</title>
<style>
@page { size: A4; margin: 16mm 14mm 18mm 14mm; }
:root { --ink:#1f2328; --rule:#d1d9e0; --soft:#f6f8fa; --accent:#1565C0; }
html { -webkit-print-color-adjust: exact; print-color-adjust: exact; }
body { font-family: "Segoe UI", Arial, sans-serif; font-size: 10.5pt; line-height: 1.5; color: var(--ink); background:#fff; margin:0; }
h1 { font-size: 20pt; margin: 0 0 10px; padding-bottom: 6px; border-bottom: 3px solid var(--accent); }
h2 { font-size: 14pt; margin: 22px 0 8px; padding-bottom: 4px; border-bottom: 1px solid var(--rule); break-after: avoid; }
h3 { font-size: 12pt; margin: 16px 0 6px; break-after: avoid; }
h4 { font-size: 10.5pt; margin: 12px 0 4px; break-after: avoid; }
p, li { orphans: 3; widows: 3; }
a { color: var(--accent); }
ul, ol { padding-left: 1.5em; margin: 4px 0 8px; }
li { margin: 2px 0; }
li > ul, li > ol { margin: 2px 0; }
blockquote { margin: 10px 0; padding: 6px 14px; border-left: 4px solid var(--accent); background: var(--soft); break-inside: avoid; }
blockquote > :first-child { margin-top: 0; }
blockquote > :last-child { margin-bottom: 0; }
table { border-collapse: collapse; margin: 8px 0 12px; width: 100%; break-inside: avoid; }
th, td { border: 1px solid var(--rule); padding: 4px 10px; text-align: left; vertical-align: top; }
th { background: var(--soft); }
thead:has(th:empty) { display:none; }
code { font-family: Consolas, monospace; font-size: 9.5pt; background: var(--soft); padding: 1px 4px; border-radius: 3px; }
pre { margin: 8px 0; break-inside: avoid; }
pre code { display:block; padding: 8px; white-space: pre-wrap; }
hr { border: 0; border-top: 1px solid var(--rule); margin: 18px 0; }
.diagram { break-inside: avoid; margin: 10px 0 14px; padding: 6px; border: 1px solid var(--rule); border-radius: 6px; text-align: center; }
.diagram svg { max-width: 100% !important; height: auto; max-height: 235mm; }
.diagram .err { color: #C62828; font-family: Consolas, monospace; text-align: left; white-space: pre-wrap; }
@page wide { size: A4 landscape; margin: 14mm; }
.diagram.wide { page: wide; border: 0; }
.diagram.wide svg { width: 100% !important; max-height: 170mm; }
.fatal, .warn { font-family: Consolas, monospace; font-size: 9.5pt; padding: 6px 10px; margin: 0 0 10px; white-space: pre-wrap; }
.fatal { color: #fff; background: #C62828; }
.warn  { color: #5d4037; background: #FFF3CD; border: 1px solid #E0C36A; }
</style>
<script>
// Show script and load errors in the PDF instead of printing a blank page
function showBanner(msg, cls) {
  const d = document.createElement('div'); d.className = cls || 'fatal'; d.textContent = msg;
  (document.body || document.documentElement).prepend(d);
}
window.addEventListener('error', e => showBanner('Script error: ' + (e.message || 'a script failed to load (check access to cdn.jsdelivr.net)')), true);
window.addEventListener('unhandledrejection', e => showBanner('Script error: ' + ((e.reason && e.reason.message) || e.reason)));
</script>
</head><body><main id="doc"></main>
<script type="module">
import { marked } from 'https://cdn.jsdelivr.net/npm/marked@12.0.2/lib/marked.esm.js';
import mermaid from 'https://cdn.jsdelivr.net/npm/mermaid@11.12.0/dist/mermaid.esm.min.mjs';
const md = __MD__;
const WIDE_SCALE = __WIDE__;   // scale below which a diagram gets a landscape page
const PORTRAIT_PX = 670;       // usable diagram width on a portrait A4 page (about 177 mm)
const esc = s => s.replace(/&/g,'&amp;').replace(/</g,'&lt;').replace(/>/g,'&gt;');
marked.use({ renderer: { code(code, lang) {
  if ((lang||'').trim() === 'mermaid') return '<div class="diagram"><pre class="mermaid">' + esc(code) + '</pre></div>';
  return false; } } });
document.getElementById('doc').innerHTML = marked.parse(md);
// Initialise first: until startOnLoad is false, Mermaid auto-renders the diagrams on page load,
// which would happen while the (awaited) elk download below is still running
mermaid.initialize({ startOnLoad:false, theme:'default', suppressErrorRendering:true, flowchart:{ useMaxWidth:true },
  // Keep box (subgraph) titles on one line - wrapped titles overlap the boxes inside them
  themeCSS: '.cluster-label div, .cluster-label span { max-width: none !important; white-space: nowrap !important; }' });
// The elk layout is a separate (large) package: load it only when the Markdown uses it
if (/(layout|defaultRenderer)["']?\s*:\s*["']?elk/i.test(md)) {
  try {
    const elk = await import('https://cdn.jsdelivr.net/npm/@mermaid-js/layout-elk@0.2.0/dist/mermaid-layout-elk.esm.min.mjs');
    mermaid.registerLayoutLoaders(elk.default);
  } catch (e) {
    showBanner('Warning: elk layout could not be loaded, elk diagrams use dagre. ' + (e.message || e), 'warn');
  }
}
await document.fonts.ready;
// Render diagrams one at a time (rendering them all at once can overlap in the PDF)
const pres = [...document.querySelectorAll('pre.mermaid')];
for (let i = 0; i < pres.length; i++) {
  const box = pres[i].parentElement;
  try {
    // Treat a typed \n in a diagram label as a line break (current Mermaid shows it literally)
    const code = pres[i].textContent.replace(/\\n/g, '<br/>');
    const { svg } = await mermaid.render('diagram' + i, code);
    pres[i].outerHTML = svg;
    // Only diagrams that would print too small on a portrait page get a landscape page
    const vb = box.querySelector('svg').viewBox.baseVal;
    if (vb && vb.width) {
      const scale = PORTRAIT_PX / vb.width;
      box.dataset.scale = scale.toFixed(2);
      if (scale < WIDE_SCALE) box.classList.add('wide');
    }
  } catch (e) {
    document.getElementById('ddiagram' + i)?.remove();   // Mermaid can leave a stray element behind
    pres[i].outerHTML = '<div class="err">Diagram ' + (i + 1) + ' error: ' + esc(String(e.message || e)) + '</div>';
  }
}
</script></body></html>
'@
# -----------------------------------------------------------------------------

#-------------------------------------------------------------------------------
# Main
#-------------------------------------------------------------------------------
try {
    Say "=== Starting $scriptName ==="

    #--- Pre-flight checks (nothing is changed until these pass) ---
    Say "=== Pre-flight checks ==="

    if (-not (Test-Path -LiteralPath $Path -PathType Leaf)) { throw "Markdown file not found: $Path" }
    $Path = (Resolve-Path -LiteralPath $Path).Path
    if (-not $OutFile) { $OutFile = [IO.Path]::ChangeExtension($Path, '.pdf') }
    $OutFile = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($OutFile)
    if ($OutFile -eq $Path) { throw "OutFile must not be the Markdown file: $OutFile" }

    if ($Browser) {
        if (-not (Test-Path -LiteralPath $Browser -PathType Leaf)) { throw "Browser not found: $Browser" }
    }
    else {
        $Browser = @(
            "${env:ProgramFiles(x86)}\Microsoft\Edge\Application\msedge.exe",
            "$env:ProgramFiles\Microsoft\Edge\Application\msedge.exe",
            "$env:ProgramFiles\Google\Chrome\Application\chrome.exe",
            "${env:ProgramFiles(x86)}\Google\Chrome\Application\chrome.exe"
        ) | Where-Object { Test-Path -LiteralPath $_ } | Select-Object -First 1
        if (-not $Browser) { throw 'Microsoft Edge or Google Chrome is required (or pass -Browser).' }
    }
    Say "Browser: $Browser"

    $text = [IO.File]::ReadAllText($Path)
    if ([string]::IsNullOrWhiteSpace($text)) { throw "Markdown file is empty: $Path" }

    # Big timeout if the elk package has to be downloaded as well
    $needsElk = $text -match '(?i)(layout|defaultRenderer)["'']?\s*:\s*["'']?elk'
    $timeBudget = if ($needsElk) { 60000 } else { 30000 }
    if ($needsElk) { Say 'Markdown uses the elk layout: it will be loaded on demand.' }

    if (-not (Test-HostReachable 'cdn.jsdelivr.net')) {
        LogWarning 'cdn.jsdelivr.net is not reachable directly (a proxy may still work). Without it the PDF shows a script error.'
    }

    $outDir = Split-Path -Parent $OutFile
    if (-not (Test-Path -LiteralPath $outDir -PathType Container)) {
        if ($WhatIf) { Say "WhatIf: would create folder $outDir" } else { EnsureDirectory -Path $outDir }
    }

    if (Test-Path -LiteralPath $OutFile) {
        LogWarning "Existing PDF will be replaced: $OutFile"
        # A stale PDF must never be mistaken for a new one; a locked file (open in a viewer) fails here
        if (-not $WhatIf -and -not (RemoveFileObject -FilePath $OutFile -TimeoutSeconds 5)) {
            throw "Cannot remove the existing PDF (open in a viewer?): $OutFile"
        }
    }

    Say 'Pre-flight checks passed.'

    if ($WhatIf) {
        Say "WhatIf: would print $Path to $OutFile (wide-page scale $WideScale, time budget $timeBudget ms)."
    }
    else {
        #--- Build the page ---
        $json  = ConvertTo-Json -InputObject $text -Compress
        $json  = $json.Replace('<', '\u003c')     # keeps "</script>" and "<!--" in the Markdown from breaking the page
        $title = ([regex]::Match($text, '(?m)^#\s+(.+)$').Groups[1].Value).Trim()
        if (-not $title) { $title = [IO.Path]::GetFileNameWithoutExtension($Path) }
        $wide  = $WideScale.ToString([Globalization.CultureInfo]::InvariantCulture)

        $page = $html.Replace('__MD__', $json).Replace('__WIDE__', $wide).Replace('__TITLE__', [Net.WebUtility]::HtmlEncode($title))
        $tmpDir  = Join-Path $env:TEMP ("md-to-pdf-" + [guid]::NewGuid().ToString('N'))
        [void](New-Item -ItemType Directory -Path $tmpDir)
        $tmpHtml = Join-Path $tmpDir 'page.html'
        [IO.File]::WriteAllText($tmpHtml, $page, [Text.UTF8Encoding]::new($false))

        #--- Print ---
        Say "Printing: $Path"
        $url = ([Uri]$tmpHtml).AbsoluteUri
        $browserArgs = @('--headless=new', '--disable-gpu', "--user-data-dir=`"$tmpDir\profile`"",
                  '--no-pdf-header-footer', "--virtual-time-budget=$timeBudget",
                  '--run-all-compositor-stages-before-draw',
                  "--print-to-pdf=`"$OutFile`"", $url)
        $p = Start-Process -FilePath $Browser -ArgumentList $browserArgs -Wait -PassThru -WindowStyle Hidden

        if (-not (Test-Path -LiteralPath $OutFile) -or (Get-Item -LiteralPath $OutFile).Length -eq 0) {
            throw "PDF was not created (browser exit code $($p.ExitCode))."
        }
        $kb = [math]::Round((Get-Item -LiteralPath $OutFile).Length / 1KB)
        LogInfo "PDF saved: $OutFile ($(Get-PdfPageCount $OutFile) pages, $kb KB)" -ForegroundColor Green
    }

    Say "=== Script Completed Successfully ==="
}
catch {
    LogError "An error occurred: $_"
    LogException "Unhandled error in $scriptName" -ErrorRecord $_
    $exitCode = 1
}
finally {
    if ($tmpDir) { Remove-Item -LiteralPath $tmpDir -Recurse -Force -ErrorAction SilentlyContinue }
    Say "Exiting with code: $exitCode"
    exit $exitCode
}

# -------------------------------------------------------------------------------
# End of Script
# -------------------------------------------------------------------------------
