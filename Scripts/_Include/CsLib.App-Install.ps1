<#
.SYNOPSIS
    Install and update applications with winget.

.DESCRIPTION
    Public functions:
        Install-Packages        Process a list of packages (id + optional scope and installer type).
        Install-WingetPackage   Install or update one package.

    Behaviour:
        Interactive (default)   Asks Install/Update, Skip or Abort for each package. For an
                                installed package it first checks whether a newer version
                                exists: if not, the package is reported up to date and no
                                question is asked; if so, the versions are shown.
        -Unattended             Installs missing packages without asking. Packages that
                                are already installed are skipped, or updated with
                                -IfInstalled Update (only when a newer version exists).
        -NoUpdateCheck          Do not check for a newer version; always offer/run the update.
        -WhatIf                 Shows what would run; nothing is installed.
        Abort                   Stops processing the list. It never exits the script.
        Installer type changed  winget cannot upgrade a package whose newer version uses a different
                                installer type (e.g. PowerShell MSI -> MSIX, exit code -1978335090).
                                Interactive: offers to uninstall and install it again. Unattended:
                                does so only with -AllowReinstall, otherwise the package is Failed.
                                Microsoft.PowerShell is never reinstalled from PowerShell 7 (the
                                uninstall would end the session); run from Windows PowerShell 5.1.

    "Already installed", "up to date" and "no update available" are reported as NoChange,
    not failures.

    If the update check gives an unclear answer (pinned package, unexpected winget output)
    the package is treated as "may have an update" and handled as before.

    Requires winget (App Installer). -PassThru returns one result object per package:
    Id, Action, ExitCode, Success.

.EXAMPLE
    Install-Packages -packages @(
        @{ id = 'Microsoft.PowerShell';       scope = 'machine' }
        @{ id = 'Git.Git';                    scope = 'machine' }
        @{ id = 'Microsoft.VisualStudioCode'; scope = 'user' }
    ) -Unattended -IfInstalled Update -PassThru

.NOTES
    Version:        1.5.2
    Author:         CShawky
    Created:        2026-10-10
    Last Modified:  2026-12-23

    Changes:        1.5.2 Add -PassSummary with central failure/abort reporting;
                            preserve -PassThru and default behaviour.
                      1.5.1 Ensure -PassThru reports missing winget and invalid package IDs
                            as failures; include aborts in failure summary.
                      1.5.0 Handles winget's "install technology is different" upgrade failure
                          (exit code -1978335090, e.g. PowerShell 7.6 MSI -> 7.7 MSIX): offers
                          uninstall + reinstall, or does it unattended with -AllowReinstall.
                          New result Action: Reinstalled. Added Get-ReinstallChoice and
                          Invoke-WingetReinstall.
                    1.4.0 Added optional DetectPath per package: when winget does not list the
                          package but that path exists (installed outside winget), the package
                          is reported as External and not installed again.
                    1.3.1 Fixed: the update check ran "winget upgrade --id", which performs the
                          upgrade. It now uses the read-only "winget list --upgrade-available".
                    1.3.0 Installed packages are checked for a newer version before asking
                          (or, unattended with -IfInstalled Update, before upgrading).
                          Up-to-date packages are not offered an update. Added
                          Get-WingetUpgradeInfo and -NoUpdateCheck.
                    1.2.1 Fixed: Install-Packages passed $null for missing scope or
                          installerType, which PowerShell converts to "" and ValidateSet
                          rejects. Optional parameters are now only passed when present.
                          An invalid value now fails that package (logged, Action Failed)
                          instead of stopping the whole list.
                    1.2.0 Added optional winget installer-type support and parameter
                          validation. Installer type is only passed to winget when
                          explicitly specified.
                    1.1.0 Reformatted and hardened. No longer overwrites $scriptName or
                          calls exit. Test-Package renamed Install-WingetPackage (old name
                          kept as an alias). Checks winget exit codes, supports -WhatIf
                          and -Unattended, validates scope, returns result objects.
                    1.0.0 Initial version
#>

#region Dependencies
#-------------------------------------------------------------------------------

# Logging comes from CsLib.All-Modules.ps1, which normally loads this file. When this
# file is run on its own, load that library (it loads this file as a component) and
# stop. Re-dot-sourcing this file later, to pick up edits, reloads normally.

#-------------------------------------------------------------------------------

if (-not (Get-Command -Name 'LogInfo' -ErrorAction SilentlyContinue)) {
    $AppInstallMasterLib = Join-Path -Path $PSScriptRoot -ChildPath 'CsLib.All-Modules.ps1'

    if (-not (Test-Path -LiteralPath $AppInstallMasterLib)) {
        throw "CsLib.App-Install.ps1 needs CsLib.All-Modules.ps1 in '$PSScriptRoot'."
    }

    . $AppInstallMasterLib

    Remove-Variable -Name 'AppInstallMasterLib' -ErrorAction SilentlyContinue
    return
}

#endregion Dependencies


#region Helpers
#-------------------------------------------------------------------------------

function Get-UserChoice {
    <# Ask what to do with a package. Returns I, U, S or A (upper case). #>

    [CmdletBinding()]
    [OutputType([string])]
    param(
        [Parameter(Mandatory)]
        [string]$Id,

        [Parameter(Mandatory)]
        [bool]$Installed,

        # Shown after "is installed", e.g. "1.2.0 -> 1.3.0"
        [string]$Detail
    )

    if ($Installed) {
        $note   = if ($Detail) { " ($Detail)" } else { '' }
        $prompt = "[$Id] is installed$note. (U)pdate, (S)kip, or (A)bort? [U/S/A]"
        $valid  = @('U', 'S', 'A')
    }
    else {
        $prompt = "[$Id] is not installed. (I)nstall, (S)kip, or (A)bort? [I/S/A]"
        $valid  = @('I', 'S', 'A')
    }

    while ($true) {
        $answer = "$(Read-Host $prompt)".Trim().ToUpper()

        if ($valid -contains $answer) {
            return $answer
        }

        LogWarning "Please enter one of: $($valid -join ', ')"
    }
}


function Get-ReinstallChoice {
    <# Ask whether to uninstall and reinstall a package. Returns $true for Reinstall, $false for Skip. #>

    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string]$Id
    )

    $prompt = "[$Id] cannot be upgraded in place. Uninstall and reinstall it? (R)einstall or (S)kip? [R/S]"

    while ($true) {
        $answer = "$(Read-Host $prompt)".Trim().ToUpper()

        if ($answer -eq 'R') { return $true }
        if ($answer -eq 'S') { return $false }

        LogWarning 'Please enter one of: R, S'
    }
}


function Invoke-WingetReinstall {
    <#
    .SYNOPSIS
        Uninstall a package, then install it again. Returns 0 on success, else the failing exit code.

    .DESCRIPTION
        Used when winget cannot upgrade in place because the installer type changed.
        The install is not attempted if the uninstall fails. If the install fails after a
        successful uninstall, the package is left uninstalled and an error says so.
    #>

    [CmdletBinding()]
    [OutputType([int])]
    param(
        [Parameter(Mandatory)]
        [string]$Id,

        # Arguments for "winget install" (from Get-WingetArgs)
        [Parameter(Mandatory)]
        [string[]]$InstallArgs
    )

    # Uninstalling the package that hosts this session would end the session mid-way.
    if ($Id -eq 'Microsoft.PowerShell' -and $PSVersionTable.PSEdition -eq 'Core') {
        LogError "Cannot reinstall $Id from PowerShell 7: the uninstall would end this session. Run this script from Windows PowerShell 5.1 (powershell.exe)."
        return 1
    }

    LogInfo "Running: winget uninstall --id $Id --exact" -ForegroundColor Green
    winget uninstall --id $Id --exact --accept-source-agreements | Out-Host
    $code = $LASTEXITCODE

    if ($code -ne 0) {
        LogError "winget uninstall failed for $Id (exit code $code). Nothing was installed."
        return $code
    }

    LogInfo "Running: winget install $($InstallArgs -join ' ')" -ForegroundColor Green
    winget install @InstallArgs | Out-Host
    $code = $LASTEXITCODE

    if ($code -ne 0) {
        LogError "$Id was uninstalled but winget install failed (exit code $code). Install it manually."
    }

    return $code
}


function Get-WingetArgs {
    <#
    .SYNOPSIS
        Build common winget arguments.

    .DESCRIPTION
        Scope and InstallerType are optional. If InstallerType is not supplied,
        --installer-type is not added and winget performs its normal automatic
        installer selection.
    #>

    [CmdletBinding()]
    [OutputType([string[]])]
    param(
        [Parameter(Mandatory)]
        [string]$Id,

        [string]$Scope,

        [string]$InstallerType
    )

    $wingetArgs = @(
        '--id', $Id,
        '--exact',
        '--source', 'winget',
        '--accept-package-agreements',
        '--accept-source-agreements'
    )

    if ($Scope) {
        $wingetArgs += @('--scope', $Scope)
    }

    if ($InstallerType) {
        $wingetArgs += @('--installer-type', $InstallerType)
    }

    return $wingetArgs
}


function Test-WingetInstalled {
    <# True when winget lists the exact package id. Uses the exit code, not just text. #>

    [CmdletBinding()]
    [OutputType([bool])]
    param(
        [Parameter(Mandatory)]
        [string]$Id
    )

    $output = winget list --id $Id --exact --accept-source-agreements 2>$null | Out-String

    ($LASTEXITCODE -eq 0) -and ($output -match [regex]::Escape($Id))
}


function Get-WingetUpgradeInfo {
    <#
    .SYNOPSIS
        Asks winget (read-only: "winget list --upgrade-available") whether an installed
        package has a newer version.

    .DESCRIPTION
        Returns an object with:
            State       Available  winget lists the package as upgradable
                        UpToDate   installed, and not in winget's upgradable list
                        Unknown    anything else (unexpected exit code)
            Installed   Installed version (best effort, from winget's table; may be $null)
            Available   Newest version (best effort; may be $null)

        The State comes from the exit code and whether the id is listed. The version
        numbers are only read from the table for display and are never relied on.
    #>

    [CmdletBinding()]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory)]
        [string]$Id
    )

    # winget exit code for "No installed package found matching input criteria" (0x8A150014)
    $notFoundCode = -1978335212

    $info = [PSCustomObject]@{
        State     = 'Unknown'
        Installed = $null
        Available = $null
    }

    # NOTE: this must stay read-only. "winget upgrade --id <id>" UPGRADES the package; only
    # "winget list --upgrade-available" just reports. The caller has already confirmed the
    # package is installed, so "not in the upgradable list" means up to date.
    $output = winget list --id $Id --exact --upgrade-available --accept-source-agreements 2>$null | Out-String
    $code   = $LASTEXITCODE

    $listed = $output -match [regex]::Escape($Id)

    if (($code -eq 0 -and -not $listed) -or $code -eq $notFoundCode) {
        $info.State = 'UpToDate'
        return $info
    }

    if ($code -ne 0 -or -not $listed) {
        return $info
    }

    $info.State = 'Available'

    # Best effort: the row reads "<Name> <Id> <Installed> <Available> <Source>"
    $line = $output -split "`r?`n" |
        Where-Object { $_ -match "(^|\s)$([regex]::Escape($Id))(\s|$)" } |
        Select-Object -First 1

    if ($line) {
        $tokens = @($line.Trim() -split '\s+')
        $index  = [array]::IndexOf($tokens, $Id)

        if ($index -ge 0 -and $index -lt ($tokens.Count - 1)) {
            $rest = @($tokens[($index + 1)..($tokens.Count - 1)] | Where-Object { $_ -notin '<', '>' })

            if ($rest.Count -ge 2) {
                $info.Installed = $rest[0]
                $info.Available = $rest[1]
            }
        }
    }

    return $info
}

#endregion Helpers


#region Public functions
#-------------------------------------------------------------------------------

function Install-WingetPackage {
    <#
    .SYNOPSIS
        Install or update one winget package.

    .PARAMETER Id
        Exact winget package id, e.g. Git.Git.

    .PARAMETER Scope
        Optional: user or machine. Machine scope normally needs elevation.

    .PARAMETER InstallerType
        Optional winget installer type. If omitted, winget automatically selects
        an appropriate installer.

    .PARAMETER Unattended
        Do not ask. Missing packages are installed; installed ones follow -IfInstalled.

    .PARAMETER IfInstalled
        With -Unattended: Skip (default) or Update packages that are already installed.
        Update only runs when a newer version exists (unless -NoUpdateCheck).

    .PARAMETER DetectPath
        Optional path that exists when the app is installed outside winget (e.g. an
        installer winget cannot match). If winget does not list the package but this path
        exists, nothing is installed or updated and the result Action is External.

    .PARAMETER NoUpdateCheck
        Do not check for a newer version of an installed package. The update is always
        offered (interactive) or run (-Unattended -IfInstalled Update).

    .PARAMETER AllowReinstall
        With -Unattended: when winget cannot upgrade in place because the installer type
        changed, uninstall the package and install it again without asking. Without this
        switch such a package is reported as Failed when unattended. Interactive runs ask.
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [string]$Id,

        [ValidateSet('user', 'machine')]
        [string]$Scope,

        [ValidateSet('wix', 'msi', 'msix', 'exe', 'inno', 'nullsoft')]
        [string]$InstallerType,

        [switch]$Unattended,

        [ValidateSet('Update', 'Skip')]
        [string]$IfInstalled = 'Skip',

        [string]$DetectPath,

        [switch]$NoUpdateCheck,

        [switch]$AllowReinstall
    )

    # winget exit codes that mean "nothing to do" (0x8A15002B and 0x8A150061)
    $noChangeCodes = @(-1978335189, -1978335135)

    # winget exit code for "newer version found, but the install technology is different" (0x8A15008E)
    $technologyChangedCode = -1978335090

    $result = [ordered]@{
        Id       = $Id
        Action   = 'None'
        ExitCode = $null
        Success  = $false
    }

    if ($Scope -eq 'machine' -and -not (Test-IsAdmin)) {
        LogWarning "$Id uses machine scope but this session is not elevated; winget may prompt or fail."
    }

    LogInfo "Checking $Id ..." -ForegroundColor Cyan

    $installed = Test-WingetInstalled -Id $Id
    $detail    = ''

    # Installed outside winget (not listed, but the app is there): leave it alone.
    if (-not $installed -and $DetectPath -and (Test-Path -LiteralPath $DetectPath)) {
        LogInfo "$Id was found at $DetectPath but is not managed by winget; skipping." -ForegroundColor DarkGray
        $result.Action  = 'External'
        $result.Success = $true
        return [PSCustomObject]$result
    }

    # Only look for a newer version when the answer matters: before asking, or before an
    # unattended update. An unattended skip needs no check.
    if ($installed -and -not $NoUpdateCheck -and (-not $Unattended -or $IfInstalled -eq 'Update')) {

        $upgrade = Get-WingetUpgradeInfo -Id $Id

        if ($upgrade.State -eq 'UpToDate') {
            LogInfo "$Id is installed and up to date." -ForegroundColor DarkGray
            $result.Action  = 'NoChange'
            $result.Success = $true
            return [PSCustomObject]$result
        }

        if ($upgrade.State -eq 'Available') {
            $detail = if ($upgrade.Installed -and $upgrade.Available) {
                "$($upgrade.Installed) -> $($upgrade.Available)"
            }
            else {
                'update available'
            }

            LogInfo "$Id update available: $detail" -ForegroundColor Yellow
        }
    }

    if ($Unattended) {
        $choice = if (-not $installed) {
            'I'
        }
        elseif ($IfInstalled -eq 'Update') {
            'U'
        }
        else {
            'S'
        }
    }
    else {
        $choice = Get-UserChoice -Id $Id -Installed $installed -Detail $detail
    }

    switch ($choice) {

        'S' {
            LogInfo "Skipping $Id" -ForegroundColor DarkGray
            $result.Action  = 'Skipped'
            $result.Success = $true
        }

        'A' {
            LogWarning 'Aborting installation.'
            $result.Action = 'Aborted'
        }

        default {
            $verb = if ($choice -eq 'U') {
                'upgrade'
            }
            else {
                'install'
            }

            $wingetArgs = Get-WingetArgs `
                -Id $Id `
                -Scope $Scope `
                -InstallerType $InstallerType

            if (-not $PSCmdlet.ShouldProcess($Id, "winget $verb")) {
                $result.Action  = 'WhatIf'
                $result.Success = $true
                break
            }

            LogInfo "Running: winget $verb $($wingetArgs -join ' ')" -ForegroundColor Green

            winget $verb @wingetArgs | Out-Host

            $code = $LASTEXITCODE
            $result.ExitCode = $code

            if ($code -eq 0) {
                $result.Action = if ($verb -eq 'upgrade') {
                    'Updated'
                }
                else {
                    'Installed'
                }

                $result.Success = $true
            }
            elseif ($noChangeCodes -contains $code) {
                LogInfo "$Id is already up to date."
                $result.Action  = 'NoChange'
                $result.Success = $true
            }
            elseif ($verb -eq 'upgrade' -and $code -eq $technologyChangedCode) {
                LogWarning "$Id has a newer version, but it uses a different installer type, so winget cannot upgrade it in place. It must be uninstalled and installed again."

                $reinstall = if ($Unattended) { [bool]$AllowReinstall } else { Get-ReinstallChoice -Id $Id }

                if ($reinstall) {
                    $code = Invoke-WingetReinstall -Id $Id -InstallArgs $wingetArgs
                    $result.ExitCode = $code

                    if ($code -eq 0) {
                        $result.Action  = 'Reinstalled'
                        $result.Success = $true
                    }
                    else {
                        $result.Action = 'Failed'
                    }
                }
                elseif ($Unattended) {
                    LogError "$Id was not reinstalled (unattended). Use -AllowReinstall, or uninstall and install it manually."
                    $result.Action = 'Failed'
                }
                else {
                    LogInfo "Skipping $Id" -ForegroundColor DarkGray
                    $result.Action  = 'Skipped'
                    $result.Success = $true
                }
            }
            else {
                LogError "winget $verb failed for $Id (exit code $code)."
                $result.Action = 'Failed'
            }
        }
    }

    [PSCustomObject]$result
}


# Older name for Install-WingetPackage
Set-Alias -Name Test-Package -Value Install-WingetPackage


function New-PackageInstallSummary {
    [CmdletBinding()]
    param([Parameter(Mandatory)][object[]]$Results)

    $failed = @($Results | Where-Object { -not $_.Success }).Count
    $aborted = @($Results | Where-Object { $_.Action -eq 'Aborted' }).Count -gt 0
    [PSCustomObject][ordered]@{
        Total   = $Results.Count
        Failed  = $failed
        Aborted = $aborted
        Success = ($failed -eq 0 -and -not $aborted)
        Results = $Results
    }
}

function Install-Packages {
    <#
    .SYNOPSIS
        Install or update a list of winget packages.

    .PARAMETER packages
        Objects or hashtables containing (names are case-insensitive):
            id              Required package id.
            scope           Optional user or machine scope.
            installerType   Optional installer type override.
            detectPath      Optional path that exists when the app is installed outside
                            winget; if winget does not list the package but the path
                            exists, the package is skipped (Action External).

        Missing or empty scope / installerType are not passed on. If installerType
        is omitted, winget performs normal automatic installer selection.

    .PARAMETER Unattended
        Do not ask (see Install-WingetPackage).

    .PARAMETER IfInstalled
        With -Unattended: Skip (default) or Update.

    .PARAMETER NoUpdateCheck
        Do not check installed packages for a newer version (see Install-WingetPackage).

    .PARAMETER AllowReinstall
        With -Unattended: uninstall and reinstall packages that winget cannot upgrade in
        place because the installer type changed (see Install-WingetPackage).

    .PARAMETER PassThru
        Return one result object per package.
    .PARAMETER PassSummary
        Return a single object: Total, Failed, Aborted, Success, Results.
        Cannot be combined with -PassThru.
    #>

    [CmdletBinding(SupportsShouldProcess = $true)]
    [OutputType([PSCustomObject])]
    param(
        [Parameter(Mandatory, Position = 0)]
        [array]$packages,

        [switch]$Unattended,

        [ValidateSet('Update', 'Skip')]
        [string]$IfInstalled = 'Skip',

        [switch]$NoUpdateCheck,

        [switch]$AllowReinstall,

        [switch]$PassThru,
        [switch]$PassSummary
    )

    if ($PassThru -and $PassSummary) {
        throw 'Specify either -PassThru or -PassSummary, not both.'
    }

    if (-not (Test-CommandAvailable 'winget')) {
        LogError 'winget was not found. Install "App Installer" from the Microsoft Store.'
        $missingResults = @(
            foreach ($pkg in $packages) {
                [PSCustomObject][ordered]@{
                    Id       = [string]$pkg.id
                    Action   = 'Failed'
                    ExitCode = $null
                    Success  = $false
                }
            }
        )
        if ($PassSummary) {
            New-PackageInstallSummary -Results $missingResults
        } elseif ($PassThru) {
            $missingResults
        }
        return
    }

    $results = [System.Collections.Generic.List[object]]::new()

    foreach ($pkg in $packages) {

        if (-not $pkg.id) {
            LogError 'A package entry has no id and was ignored.'
            $results.Add([PSCustomObject][ordered]@{
                Id       = ''
                Action   = 'Failed'
                ExitCode = $null
                Success  = $false
            })
            continue
        }

        # Only pass optional values that are present: $null becomes "" for a [string]
        # parameter, and "" fails ValidateSet.
        $params = @{
            Id            = [string]$pkg.id
            Unattended    = $Unattended
            IfInstalled   = $IfInstalled
            NoUpdateCheck = $NoUpdateCheck
            AllowReinstall = $AllowReinstall
        }

        if ($pkg.scope)         { $params.Scope         = [string]$pkg.scope }
        if ($pkg.installerType) { $params.InstallerType = [string]$pkg.installerType }
        if ($pkg.detectPath)    { $params.DetectPath    = [string]$pkg.detectPath }

        try {
            $outcome = Install-WingetPackage @params
        }
        catch {
            LogError "Package $($pkg.id) not processed: $($_.Exception.Message)"

            $outcome = [PSCustomObject][ordered]@{
                Id       = [string]$pkg.id
                Action   = 'Failed'
                ExitCode = $null
                Success  = $false
            }
        }

        $results.Add($outcome)

        if ($outcome.Action -eq 'Aborted') {
            break
        }
    }

    $summary = New-PackageInstallSummary -Results $results.ToArray()
    LogInfo "Packages processed: $($summary.Total), failed: $($summary.Failed), aborted: $($summary.Aborted)"

    if ($PassSummary) {
        $summary
    } elseif ($PassThru) {
        $results.ToArray()
    }
}

#endregion Public functions


#-------------------------------------------------------------------------------
# Library initialisation
#-------------------------------------------------------------------------------

LogInfo 'CsLib.App-Install.ps1 loaded successfully'

#-------------------------------------------------------------------------------
# End of Script Library
#-------------------------------------------------------------------------------
