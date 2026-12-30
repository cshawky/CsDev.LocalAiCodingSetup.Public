# CsLib function reference (`C:\Dev\_Config\Scripts\_Include`)

Library version 2.0.6. Dot-source **only** `CsLib.All-Modules.ps1` (use the block in `..\_Templates\PowershellTemplate.ps1`); it loads all modules.

## Agent rules
- Log with `LogInfo`, `LogWarning`, `LogError`. `LogMessage`, `LogWarn`, `WriteInfo` and `common.ps1` no longer exist.
- Log functions never write to the output stream.
- Check admin with `if (-not (Test-IsAdmin))`. Never `IsAdmin -eq $false`.
- Reuse these functions before writing new ones. `[x]` = optional parameter.

## CsLib.All-Modules.ps1

| Function | Parameters | Purpose / returns |
|---|---|---|
| `LogInfo` | `Message [-ForegroundColor] [-Quiet]` | Console and log file. `-Quiet` = file only |
| `LogWarning` | same | Yellow warning |
| `LogError` | same | Red error; does not exit or throw |
| `LogException` | `Message [-ErrorRecord] [-Show]` | Exception and stack; file only unless `-Show` |
| `LogWrite` | `Message [-ForegroundColor] [-Quiet]` | Core writer used by the above |
| `LogPaths` | none | Log the path variables |
| `Initialize-CsLog` | none | Create or reset the log (runs on load) |
| `Get-DevBasePath` | `[-StartPath]` | Dev base folder; throws if not found |
| `Test-IsAdmin` / `IsAdmin` | none | bool |
| `EnsureDirectory` | `-Path` | Create if missing; throws on failure |
| `RemoveFileObject` | `FilePath [-TimeoutSeconds 20]` | Delete and wait; bool |
| `RemoveZoneIdentifier` | `[Path] [-WhatIf]` | Unblock files recursively; bool |
| `EnsureSymbolicLink` | `-LinkPath -TargetPath` | Deprecated: use `Set-RedirectPath` |
| `SetUserEnvVarIfChanged` | `-Name -Value` | Set User and Process environment variable |
| `Test-CommandAvailable` | `-Name` | bool |
| `Invoke-NativeCommand` | `-Command {scriptblock} [-PassThru]` | Run exe, log result; exit code with `-PassThru` |
| `Pause` | `[-Message]` | Wait for key when interactive |

Log file: `$CsDev_Temp\Log\<MainScript>.log`, reset each run unless `$LogAppend = $true` before loading.

Variables: `$CsDev_Base`, `_Config`, `_Private`, `_Temp`, `_Test`, `_Agents`, `_Scripts`, `_PrivateScripts`, `_Servers`, `_Models1`, `_Models2` (all prefixed `$CsDev`), `$LibraryPath`, `$Coli_Tools`, `$Coli_Bin`, `$Logfile`, `$MainScript`, `$MainScriptName`, `$CsLibVersion`.

## CsLib.App-Install.ps1 (winget)

| Function | Parameters | Purpose / returns |
|---|---|---|
| `Install-Packages` | `-packages @(@{id; scope; installerType; detectPath}) [-Unattended] [-IfInstalled Skip\|Update] [-NoUpdateCheck] [-AllowReinstall] [-PassThru \| -PassSummary] [-WhatIf]` | Process a list. PassThru: `Id, Action, ExitCode, Success`. PassSummary: `Total, Failed, Aborted, Success, Results` |
| `Install-WingetPackage` (alias `Test-Package`) | `Id [-Scope user\|machine] [-InstallerType] [-DetectPath]` plus the switches above except PassThru/PassSummary | One package; always returns a result object |

Internal: `Get-UserChoice`, `Get-ReinstallChoice`, `Invoke-WingetReinstall`, `Get-WingetArgs`, `Test-WingetInstalled`, `Get-WingetUpgradeInfo`, `New-PackageInstallSummary`.

## CsLib.Redirect-Path.ps1 (junctions and symlinks)

| Function | Parameters | Purpose / returns |
|---|---|---|
| `Get-RedirectPath` | `Source [Destination]` | `Source, Exists, Kind, IsLink, LinkType, Target, TargetExists, IsCorrect` |
| `Set-RedirectPath` | `Source Destination -LinkType Junction\|SymbolicLink [-BackupSource] [-BackupDest] [-Quiet] [-PassThru] [-WhatIf]` | Create/repair with rollback. Junction = folder, SymbolicLink = file. PassThru: `Success, Action, Message, BackupPaths` |

Internal: `Resolve-RedirectFullPath`, `Test-RedirectSamePath`, `Test-RedirectIsUnder`, `Get-RedirectItem`, `Test-RedirectIsFolder`, `Test-RedirectIsLink`, `ConvertFrom-RedirectLinkTarget`, `Confirm-RedirectKind`, `Confirm-RedirectStep`, `New-RedirectBackupName`, `Invoke-RedirectRollback`.

## CsLib.Git.ps1

All take `-RepositoryPath` and `[-Quiet]`; all throw on failure.

| Function | Other parameters | Purpose / returns |
|---|---|---|
| `Invoke-CsGit` | `-Arguments string[] [-ShowOutput]` | Run git; returns stdout unless `-ShowOutput`. No secrets in arguments |
| `Assert-CsGitRepositoryRoot` | | Throw if path is not the repo root |
| `Update-CsGitTags` | `[-Remote origin]` | Fetch tags |
| `Get-CsGitStableTags` | `[-MajorVersion 2] [-Count 0]` | `vX.Y.Z` tags, newest first |
| `Get-CsGitTagCommit` | `-Tag` | Full commit ID |
| `Select-CsGitStableTag` | `[-MajorVersion 2] [-Count 5] [-Tag] [-IncludeDev]` | Prompt/validate: `Tag, Version, Commit, Kind, Ref` (`Date` for Dev) |
| `Restore-CsGitTrackedFiles` | `[-DiscardChanges]` | **Destructive** `reset --hard`; needs the switch if changes exist |
| `Set-CsGitDetachedCommit` | `-Commit` (full hash) | Detached checkout, verified |

## CsLib.Process.ps1

| Function | Parameters | Purpose / returns |
|---|---|---|
| `Request-CsProcessStopByExecutableRoot` | `-PathRoot string[] [-TimeoutSeconds 15] [-Prompt] [-Quiet]` | Find, confirm, stop, verify. Usual entry point |
| `Get-CsProcessByExecutableRoot` | `-PathRoot` | Process objects under the folders |
| `Write-CsProcessList` | `-Process` | Log them |
| `Confirm-CsProcessStop` | `-Process [-Prompt]` | bool |
| `Stop-CsProcessList` | `-Process [-TimeoutSeconds]` | Force stop and verify |

## CsLib.Elevation.ps1

| Function | Parameters | Purpose / returns |
|---|---|---|
| `RunAsAdmin` | `[-NoKeepOpen]` | Relaunch calling script elevated, then **exit** the caller |
| `Start-ElevatedScript` | `ScriptPath [BoundParameters] [-KeepOpen] [-WhatIf]` | Exit code; 1223 = UAC declined. Throws if already elevated |

Internal: `ConvertTo-CsPsLiteral`, `ConvertTo-CsArgumentText`.

## Tests
`Test.CsLib.<Module>.ps1` exists for All-Modules, App-Install, Elevation, Git and Redirect-Path. None for Process.
