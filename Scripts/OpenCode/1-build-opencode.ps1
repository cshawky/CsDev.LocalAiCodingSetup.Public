#Requires -Version 5.1
<#
.SYNOPSIS
    Update, build, archive and deploy OpenCode Windows x64 using CsLib.
.DESCRIPTION
    Read-only release build clone: discards tracked changes before updating and after success.
    Archives managed deployment files under _Archive\yyyyMMdd\<unique run>.
    Deploys the entire unpacked Electron distribution, not just its executable.
    No git clean. Build outputs remain on failure.
.PARAMETER ReleaseTag
    Optional stable V2 Git tag or dev. If omitted, display five dated V2 tags and Latest Dev.
    Only exact v2.X.Y tags are accepted; no GitHub release API is used.
.PARAMETER Quiet
    Suppress routine script messages; native build output still displays.
.PARAMETER WhatIf
    Fetch tags, prompt for selection and report the plan without checkout or build.
    Library initialisation writes its normal log; fetching updates Git metadata.
.NOTES
    Version: 3.5.0
    -AutoLatest: build highest stable v2 tag; skips if already deployed (-Force overrides).
    OpenCode can stay running during the build; you are asked to stop it before deployment.
    Author: CShawky
    Last Modified: 2026-12-09
    Requires CsLib.All-Modules.ps1 with CsLib.Git.ps1, CsLib.Process.ps1 and companion modules.
    Plugin list downloads npm archives only; does not enable plugins.
#>
[CmdletBinding()]
param(
    [string]$RepoPath = 'C:\Dev\Agents\OpenCode\repo',
    [string]$DeployPath = 'C:\Dev\Agents\OpenCode',
    [string]$ReleaseTag,
    [switch]$Quiet,
    [switch]$WhatIf,
    [switch]$AutoLatest,
    [switch]$Force
)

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


#region Configuration
# Detached HEAD at the selected release is intentional.
# --single selects native Windows x64 after the host check.
$DesktopName = 'opencode-desktop-win-x64.exe'
# Reviewed npm package specifications; pin versions for repeatability.
# Download only: these archives are NOT installed or enabled in OpenCode.
$Plugins = @(
    # 'your-reviewed-plugin@1.2.3'
)
$exitCode = 0
$originalLocation = Get-Location
$runID = (Get-Date -Format 'HHmmssfff') + '-' + [guid]::NewGuid().ToString('N').Substring(0,8)
$stage = $null
$savedEnvironment = @{}
foreach ($name in @('OPENCODE_CHANNEL','OPENCODE_VERSION','OPENCODE_CLI_DIST','OPENCODE_BUMP','OPENCODE_RELEASE')) {
    $savedEnvironment[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}
#endregion

#region Helpers
function Invoke-BuildStep {
    param([string]$Name, [scriptblock]$Command)
    LogInfo "--- $Name ---" -ForegroundColor Cyan -Quiet:$Quiet
    # Use the library's native-command wrapper; it handles PS 5.1 stderr.
    $code = Invoke-NativeCommand -Command $Command -PassThru
    if ($code -ne 0) { throw "$Name failed with exit code $code." }
    LogInfo "PASS  $Name" -ForegroundColor Green -Quiet:$Quiet
}
function Assert-SafeName {
    param([string]$Name)
    if ([string]::IsNullOrWhiteSpace($Name) -or $Name -in @('.', '..') -or
        $Name.IndexOfAny([IO.Path]::GetInvalidFileNameChars()) -ge 0 -or
        $Name -match '^(repo|_Archive|~Plugins|\.build-stage.*|deployment-manifest\.json)$') {
        throw "Unsafe deployment item: '$Name'."
    }
}
function Assert-SameFile {
    param([string]$Source, [string]$Destination)
    if ((Get-FileHash -LiteralPath $Source -Algorithm SHA256).Hash -ne
        (Get-FileHash -LiteralPath $Destination -Algorithm SHA256).Hash) {
        throw "Hash verification failed: $Destination"
    }
}
#endregion

try {
    LogInfo '=== OpenCode Windows Build ===' -ForegroundColor Cyan -Quiet:$Quiet
    if (-not $Quiet) { LogPaths }
    $RequiredGitFunctions = @(
        'Invoke-CsGit'
        'Assert-CsGitRepositoryRoot'
        'Update-CsGitTags'
        'Get-CsGitStableTags'
        'Get-CsGitTagCommit'
        'Select-CsGitStableTag'
        'Restore-CsGitTrackedFiles'
        'Set-CsGitDetachedCommit'
    )
    foreach ($functionName in $RequiredGitFunctions) {
        if (-not (Get-Command $functionName -CommandType Function -ErrorAction SilentlyContinue)) {
            throw "Missing Git library function: $functionName. Install CsLib.Git.ps1 beside the master include."
        }
    }
    if (-not (Get-Command Select-CsGitStableTag).Parameters.ContainsKey('IncludeDev')) {
        throw 'CsLib.Git v1.1.0 or later is required (IncludeDev parameter missing).'
    }
    $RequiredProcessFunctions = @(
        'Get-CsProcessByExecutableRoot'
        'Write-CsProcessList'
        'Confirm-CsProcessStop'
        'Stop-CsProcessList'
        'Request-CsProcessStopByExecutableRoot'
    )
    foreach ($functionName in $RequiredProcessFunctions) {
        if (-not (Get-Command $functionName -CommandType Function -ErrorAction SilentlyContinue)) {
            throw "Missing Process library function: $functionName. Install CsLib.Process.ps1 beside the master include."
        }
    }
    foreach ($command in @('git','bun','bunx')) {
        if (-not (Test-CommandAvailable $command)) { throw "Missing command: $command" }
    }
    if (-not (Test-Path -LiteralPath $RepoPath -PathType Container)) { throw "Missing repo: $RepoPath" }
    $RepoPath = (Resolve-Path -LiteralPath $RepoPath).Path
    $DeployPath = [IO.Path]::GetFullPath($DeployPath).TrimEnd('\')
    if ($RepoPath -ieq $DeployPath) { throw 'RepoPath and DeployPath must differ.' }
    Set-Location -LiteralPath $RepoPath
    Assert-CsGitRepositoryRoot -RepositoryPath $RepoPath -Quiet:$Quiet
    Update-CsGitTags -RepositoryPath $RepoPath -Quiet:$Quiet
    # Capture as an array so logging leakage or multiple results fail explicitly.
    # Explicitly refresh origin/dev; pin the fetched commit during selection.
    Invoke-CsGit -RepositoryPath $RepoPath -Arguments @('fetch','origin','+refs/heads/dev:refs/remotes/origin/dev') -ShowOutput -Quiet:$Quiet
    if ($AutoLatest) {
        if ($ReleaseTag) { throw 'Use either -AutoLatest or -ReleaseTag, not both.' }
        # Highest version number, not newest tag date.
        $ReleaseTag = Get-CsGitStableTags -RepositoryPath $RepoPath -MajorVersion 2 |
            Sort-Object { [version]$_.Substring(1) } -Descending | Select-Object -First 1
        if (-not $ReleaseTag) { throw 'No stable v2 tag found.' }
        LogInfo "AutoLatest: $ReleaseTag"
    }
    $selectionResults = @(
        Select-CsGitStableTag -RepositoryPath $RepoPath -MajorVersion 2 -Count 5 -Tag $ReleaseTag -IncludeDev -Quiet:$Quiet
    )
    if ($selectionResults.Count -ne 1 -or $null -eq $selectionResults[0]) {
        throw 'Git tag selection must return exactly one non-null release object.'
    }
    $selectedRelease = $selectionResults[0]
    foreach ($propertyName in @('Tag', 'Version', 'Commit')) {
        $property = $selectedRelease.PSObject.Properties[$propertyName]
        if ($null -eq $property -or $property.Value -isnot [string] -or
            [string]::IsNullOrWhiteSpace($property.Value)) {
            throw "Git tag selection returned a missing or invalid '$propertyName' string property."
        }
    }
    $isDev = $selectedRelease.Tag -ceq 'dev'
    if ($isDev) {
        if ($selectedRelease.Version -cnotmatch '^0\.0\.0-dev-[0-9a-f]{12}$') { throw 'Invalid development version.' }
    }
    else {
        if ($selectedRelease.Tag -cnotmatch '^v2\.[0-9]+\.[0-9]+$') { throw 'Invalid stable V2 tag.' }
        if ($selectedRelease.Version -cne $selectedRelease.Tag.Substring(1)) { throw 'Tag/version mismatch.' }
    }
    if ($selectedRelease.Commit -notmatch '^(?:[0-9a-fA-F]{40}|[0-9a-fA-F]{64})$') {
        throw 'Git tag selection must return a full 40- or 64-character hexadecimal commit ID.'
    }
    # Re-resolve the tag to verify the returned commit before any checkout/reset.
    if ($isDev) {
        $resolvedCommit = Invoke-CsGit -RepositoryPath $RepoPath -Arguments @('rev-parse','--verify','refs/remotes/origin/dev^{commit}') -Quiet:$Quiet
    }
    else {
        $resolvedCommit = Get-CsGitTagCommit -RepositoryPath $RepoPath -Tag $selectedRelease.Tag -Quiet:$Quiet
    }
    if ($resolvedCommit -ine $selectedRelease.Commit) {
        throw 'Git tag selection commit does not match the selected tag.'
    }
    $tag = $selectedRelease.Tag
    $version = $selectedRelease.Version
    $commit = $selectedRelease.Commit
    LogInfo 'PASS  Git release selection validated' -ForegroundColor Green -Quiet:$Quiet
    LogInfo "Selected V2 tag: $tag; commit: $commit" -ForegroundColor Green -Quiet:$Quiet
    $deployed = Join-Path $DeployPath 'deployment-manifest.json'
    if ($AutoLatest -and -not $Force -and (Test-Path -LiteralPath $deployed) -and
        (Get-Content -LiteralPath $deployed -Raw | ConvertFrom-Json).Commit -eq $commit) {
        LogInfo "$tag is already deployed. Nothing to do (use -Force to rebuild)."
        return
    }
    if ($WhatIf) {
        LogInfo "PLAN: fetch $tag; discard tracked edits; detach at its commit; install locked dependencies."
        LogInfo 'PLAN: build Windows x64 baseline CLI; production Desktop using local CLI; verify bundled CLI hash.'
        LogInfo "PLAN: stage full Desktop as $DesktopName; archive; deploy; hash-verify; clean explicit outputs."
        LogInfo "PLAN: download $($Plugins.Count) optional plugin archives; no activation. Only tag-fetch metadata and library logs changed; no checkout/build/deployment."
    }
    else {
        # OpenCode Desktop and CLI services can remain active after their UI exits.
        # Detection is path-scoped; termination occurs only after explicit user consent.
        $OpenCodeProcessRoots = @(
            $DeployPath
            (Join-Path $env:APPDATA 'ai.opencode.desktop')
            (Join-Path $env:APPDATA 'ai.opencode.desktop.dev')
        )
        Restore-CsGitTrackedFiles -RepositoryPath $RepoPath -DiscardChanges -Quiet:$Quiet
        Set-CsGitDetachedCommit -RepositoryPath $RepoPath -Commit $commit -Quiet:$Quiet
        $branch = "release $tag (detached)"
        LogInfo "Source: $branch / $commit" -Quiet:$Quiet
        # This script supports the Electron packages/cli release layout.
        # Stop rather than build a different branch or silently use a legacy layout.
        foreach ($relative in @('packages/cli/script/build.ts','packages/desktop/script/build.ts','packages/desktop/package.json')) {
            if (-not (Test-Path -LiteralPath (Join-Path $RepoPath $relative))) {
                throw "Release $tag has an unsupported build layout: missing $relative. No fallback to dev."
            }
        }
        $cliBuildText = Get-Content -LiteralPath (Join-Path $RepoPath 'packages/cli/script/build.ts') -Raw
        if ($cliBuildText -notmatch '--single') { throw 'Release CLI build script does not expose the expected --single option.' }
        if ($cliBuildText -notmatch '--baseline') { throw 'Release CLI build script does not expose the required --baseline option.' }
        $desktopBuildText = Get-Content -LiteralPath (Join-Path $RepoPath 'packages/desktop/script/build.ts') -Raw
        if ($desktopBuildText -notmatch 'copyBuiltCliToResources|OPENCODE_CLI_DIST') {
            throw 'Cannot establish local CLI support in this release Desktop build. Stopping.'
        }
        $desktopPackage = Get-Content -LiteralPath (Join-Path $RepoPath 'packages/desktop/package.json') -Raw | ConvertFrom-Json
        if (-not $desktopPackage.scripts.build -or -not $desktopPackage.scripts.pack) {
            throw 'Release Desktop package must expose build and pack scripts.'
        }
        # No embedded native-command quotes: compatible with PS 5.1 argument passing.
        $hostPlatform = @(& bun --print process.platform)
        if ($LASTEXITCODE -ne 0) { throw 'Unable to determine Bun platform.' }
        $hostArch = @(& bun --print process.arch)
        if ($LASTEXITCODE -ne 0 -or ($hostPlatform -join '').Trim() -ne 'win32' -or ($hostArch -join '').Trim() -ne 'x64') {
            throw 'This build script requires native Windows x64 Bun.'
        }
        # Match the release version explicitly; do not invent a dev timestamp.
        $env:OPENCODE_VERSION = $version
        if ($isDev) { $env:OPENCODE_CHANNEL = 'dev' } else { $env:OPENCODE_CHANNEL = 'latest' }
        $env:OPENCODE_CLI_DIST = Join-Path $RepoPath 'packages\cli\dist'
        Remove-Item Env:OPENCODE_BUMP -ErrorAction SilentlyContinue
        Remove-Item Env:OPENCODE_RELEASE -ErrorAction SilentlyContinue
        # Remove only explicit generated output directories, before building,
        # so old dev artifacts cannot satisfy artifact discovery.
        foreach ($relative in @('packages\cli\dist','packages\desktop\dist','packages\desktop\out')) {
            $output = Join-Path $RepoPath $relative
            if (Test-Path -LiteralPath $output) { Remove-Item -LiteralPath $output -Recurse -Force }
        }
        Invoke-BuildStep 'Install release dependencies (frozen lockfile)' { bun install --frozen-lockfile }
        Invoke-BuildStep 'Build release CLI for Windows x64 baseline' { bun packages/cli/script/build.ts --single --baseline }
        # Desktop Windows x64 explicitly requires the baseline CLI package.
        $cli = Join-Path $RepoPath 'packages\cli\dist\cli-windows-x64-baseline\bin\opencode.exe'
        if (-not (Test-Path -LiteralPath $cli -PathType Leaf)) {
            throw "Windows x64 baseline CLI executable not found: $cli"
        }
        LogInfo "Selected CLI artifact: $cli" -ForegroundColor Green -Quiet:$Quiet
        Set-Location -LiteralPath (Join-Path $RepoPath 'packages\desktop')
        $VersionOutput = @(& $cli --version)
        $VersionExitCode = $LASTEXITCODE
        $VersionText = ($VersionOutput -join "`n").Trim()

        if ($VersionExitCode -ne 0) {
            throw "CLI version command failed with exit code $VersionExitCode."
        }

        # Normalise display prefixes; retain an exact version comparison.
        # Accept 2.2.5, v2.2.5 and opencode v2.2.5, including dev suffixes.
        $VersionPattern = '^(?:opencode\s+)?v?(?<Version>\d+\.\d+\.\d+(?:-[0-9A-Za-z.-]+)?(?:\+[0-9A-Za-z.-]+)?)$'
        $VersionMatch = [System.Text.RegularExpressions.Regex]::Match(
            $VersionText,
            $VersionPattern,
            [System.Text.RegularExpressions.RegexOptions]::IgnoreCase
        )
        if (-not $VersionMatch.Success) {
            throw "Unrecognised CLI version output: '$VersionText'"
        }
        $ActualVersion = $VersionMatch.Groups['Version'].Value
        if ($ActualVersion -cne $version) {
            throw "CLI version mismatch. Expected '$version'; reported '$ActualVersion'."
        }
        LogInfo "PASS  CLI version verified: $ActualVersion" -ForegroundColor Green -Quiet:$Quiet

        # Production packaging intentionally retained for BOTH selections:
        # it requires the local CLI and uses the same Desktop profile/deployment.
        $env:OPENCODE_CHANNEL = 'prod'
        Invoke-BuildStep 'Build production Desktop using local CLI' { bun run build }
        $bundledCli = Join-Path $RepoPath 'packages\desktop\resources\opencode-cli.exe'
        if (-not (Test-Path -LiteralPath $bundledCli -PathType Leaf)) {
            throw 'Expected locally bundled CLI not found in Desktop resources. No deployment performed.'
        }
        Assert-SameFile $cli $bundledCli
        LogInfo 'PASS  Desktop resource CLI matches locally compiled CLI' -ForegroundColor Green -Quiet:$Quiet
        Invoke-BuildStep 'Package production Desktop' { bun run pack }
        $unpacked = Join-Path $RepoPath 'packages\desktop\dist\win-unpacked'
        $desktop = Join-Path $unpacked 'OpenCode.exe'
        if (-not (Test-Path -LiteralPath $desktop -PathType Leaf)) {
            throw "Production Desktop artifact not found: $desktop. Refusing dev artifact fallback."
        }
        foreach ($file in @($cli,$desktop)) {
            if (-not (Test-Path -LiteralPath $file -PathType Leaf)) { throw "Missing build artifact: $file" }
        }
        EnsureDirectory -Path $DeployPath
        $stage = Join-Path $DeployPath ('.build-stage-' + $runID)
        EnsureDirectory -Path $stage
        foreach ($item in Get-ChildItem -LiteralPath $unpacked -Force) {
            Copy-Item -LiteralPath $item.FullName -Destination $stage -Recurse -Force
        }
        Rename-Item -LiteralPath (Join-Path $stage 'OpenCode.exe') -NewName $DesktopName
        # Preserve the matching Electron WER helper name if supplied.
        $wer = Join-Path $stage 'OpenCode_wer.dll'
        if (Test-Path -LiteralPath $wer) {
            Rename-Item -LiteralPath $wer -NewName 'opencode-desktop-win-x64_wer.dll'
        }
        Copy-Item -LiteralPath $cli -Destination (Join-Path $stage 'opencode.exe') -Force
        Assert-SameFile $cli (Join-Path $stage 'opencode.exe')
        Assert-SameFile $desktop (Join-Path $stage $DesktopName)
        $newNames = @(Get-ChildItem -LiteralPath $stage -Force | Select-Object -ExpandProperty Name)
        foreach ($name in $newNames) { Assert-SafeName $name }
        $manifest = Join-Path $DeployPath 'deployment-manifest.json'
        $oldNames = @('opencode.exe', $DesktopName)
        if (Test-Path -LiteralPath $manifest) {
            $previous = Get-Content -LiteralPath $manifest -Raw | ConvertFrom-Json
            $oldNames = @($previous.Items)
        }
        foreach ($name in $oldNames) { Assert-SafeName $name }
        # Never overwrite unrelated existing files on first deployment.
        foreach ($name in $newNames) {
            if ((Test-Path -LiteralPath (Join-Path $DeployPath $name)) -and $name -notin $oldNames) {
                throw "Unmanaged destination exists: $name. Resolve manually; nothing deployed."
            }
        }
        Request-CsProcessStopByExecutableRoot `
            -PathRoot $OpenCodeProcessRoots `
            -TimeoutSeconds 15 `
            -Prompt 'OpenCode processes are still running. Stop them and deploy the new build? [y/N]' `
            -Quiet:$Quiet
        $archive = Join-Path (Join-Path (Join-Path $DeployPath '_Archive') (Get-Date -Format 'yyyyMMdd')) $runID
        EnsureDirectory -Path $archive
        $existing = @($oldNames | Where-Object { Test-Path -LiteralPath (Join-Path $DeployPath $_) })
        foreach ($name in $existing) {
            Copy-Item -LiteralPath (Join-Path $DeployPath $name) -Destination $archive -Recurse -Force
        }
        if (Test-Path -LiteralPath $manifest) { Copy-Item -LiteralPath $manifest -Destination $archive }
        $deploymentStarted = $false
        try {
            $deploymentStarted = $true
            foreach ($name in $existing) { Remove-Item -LiteralPath (Join-Path $DeployPath $name) -Recurse -Force }
            foreach ($name in $newNames) {
                Copy-Item -LiteralPath (Join-Path $stage $name) -Destination $DeployPath -Recurse -Force
            }
            # Verify every deployed file, including Electron resources.
            foreach ($file in Get-ChildItem -LiteralPath $stage -Recurse -File -Force) {
                $relative = $file.FullName.Substring($stage.Length).TrimStart('\')
                Assert-SameFile $file.FullName (Join-Path $DeployPath $relative)
            }
            [pscustomobject]@{ ReleaseTag=$tag; SourceKind=$selectedRelease.Kind; Version=$version; Channel='prod'; Commit=$commit; Built=(Get-Date).ToString('o'); Items=$newNames } |
                ConvertTo-Json -Depth 5 | Set-Content -LiteralPath $manifest -Encoding UTF8
        }
        catch {
            $failure = $_
            LogError 'Deployment failed. Attempting restoration from archive.'
            if ($deploymentStarted) {
                try {
                    foreach ($name in @($newNames + $oldNames | Select-Object -Unique)) {
                        $path = Join-Path $DeployPath $name
                        if (Test-Path -LiteralPath $path) { Remove-Item -LiteralPath $path -Recurse -Force }
                    }
                    foreach ($name in $existing) { Copy-Item -LiteralPath (Join-Path $archive $name) -Destination $DeployPath -Recurse -Force }
                    if (Test-Path -LiteralPath (Join-Path $archive 'deployment-manifest.json')) {
                        Copy-Item -LiteralPath (Join-Path $archive 'deployment-manifest.json') -Destination $manifest -Force
                    }
                    elseif (Test-Path -LiteralPath $manifest) { Remove-Item -LiteralPath $manifest -Force }
                    LogWarning 'Previous deployment restored.'
                }
                catch { LogException 'Rollback failed; restore manually from archive' -ErrorRecord $_ -Show }
            }
            throw $failure
        }
        LogInfo 'PASS  Deployment hashes verified' -ForegroundColor Green -Quiet:$Quiet
        LogInfo '--- Optional plugin downloads ---' -ForegroundColor Cyan -Quiet:$Quiet
        if ($Plugins.Count) {
            $pluginPath = Join-Path $DeployPath '~Plugins'
            EnsureDirectory -Path $pluginPath
            Set-Location -LiteralPath $pluginPath
            foreach ($plugin in $Plugins) {
                if ($plugin.StartsWith('-')) { throw 'Plugin specification cannot start with a dash.' }
                Invoke-BuildStep "Download plugin archive: $plugin" { bunx npm pack $plugin --ignore-scripts }
            }
            LogWarning 'Plugin archives downloaded only; compatibility and activation require separate review.'
        }
        Set-Location -LiteralPath $RepoPath
        LogInfo '--- Cleanup ---' -ForegroundColor Cyan -Quiet:$Quiet
        # Explicit generated directories only. No git clean or node_modules removal.
        foreach ($relative in @('packages\cli\dist','packages\cli\.bun-cache','packages\desktop\dist','packages\desktop\out')) {
            $path = Join-Path $RepoPath $relative
            if (Test-Path -LiteralPath $path) {
                Remove-Item -LiteralPath $path -Recurse -Force
                LogInfo "Removed: $path" -Quiet:$Quiet
            }
        }
        Restore-CsGitTrackedFiles -RepositoryPath $RepoPath -DiscardChanges -Quiet:$Quiet
        Remove-Item -LiteralPath $stage -Recurse -Force
        $stage = $null
        LogInfo '=== Summary ===' -ForegroundColor Cyan
        LogInfo "PASS  CLI: $(Join-Path $DeployPath 'opencode.exe')" -ForegroundColor Green
        LogInfo "PASS  Desktop: $(Join-Path $DeployPath $DesktopName)" -ForegroundColor Green
        LogInfo "Release: $tag; Commit: $commit; Archive: $archive; Log: $logfile"
    }
}
catch {
    $exitCode = 1
    LogException 'OpenCode build/deployment failed' -ErrorRecord $_ -Show
    if ($stage) { LogWarning "Staging retained for diagnosis: $stage" }
    LogWarning 'No failure-path build cleanup performed. Inspect the log and retained artifacts.'
}
finally {
    foreach ($name in $savedEnvironment.Keys) {
        [Environment]::SetEnvironmentVariable($name, $savedEnvironment[$name], 'Process')
    }
    Set-Location -LiteralPath $originalLocation.Path
    LogInfo "Finished with exit code: $exitCode. Log: $logfile" -ForegroundColor Cyan
}
exit $exitCode
