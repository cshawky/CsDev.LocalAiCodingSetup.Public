# CsDev package management

Version: 1.1.0 | Windows PowerShell 5.1 | Machine-first installation

[Repository overview](../../README.md) | [Installation and maintenance](./README.md)

## Files and locations

| File | Location | Purpose |
|---|---|---|
| `Packages.psd1` | Public `CSDEV_SCRIPTS\_Install` | Ordered baseline package definitions |
| `Packages.Private.psd1` (template) | Public `CSDEV_SCRIPTS\_Install\_Templates` | Seed file for private configuration |
| `Packages.psd1` (private) | `CSDEV_PRIVATESCRIPTS\_Install` | Local overrides and private-only packages |
| `1-install-dev-packages.ps1` | Public `_Install` | Install/update included packages |
| `1-uninstall-dev-packages.ps1` | Public `_Install` | Inventory/uninstall included packages |
| `1-0b-create-private-config.ps1` | Public `_Install` | Create missing private config only |
| `CsLib.Package-Config.ps1` | Public `_Include` | Validate and merge ordered PSD1 files |
| `CsLib.App-Uninstall.ps1` | Public `_Include` | Registered/native uninstall discovery |
| `CsDevPackageManager.xlsx` | Public `_Install` | Excel visualisation template |
| `1-export-dev-packages.ps1` | Public `_Install` | Read-only merged inventory export for Excel |
| `CsDevPackageManager.bas` | Public `_Install` | VBA import macro for Excel |

`CSDEV_SCRIPTS` and `CSDEV_PRIVATESCRIPTS` must point to the corresponding `Scripts` directories. If the environment variables are absent, the configuration library uses `CsDev_Scripts` and `CsDev_PrivateScripts` supplied by the master include.

## Merge and ordering rules

1. Public `Packages` entries are processed in their literal PSD1 array order.
2. A matching private entry overrides **only properties explicitly present**. Its position remains that of the public entry.
3. Private-only entries are appended in their literal private-file order.
4. `Priority` is computed at runtime from this combined order. **Do not store Priority in PSD1.**
5. Package IDs are unique per file and matched case-insensitively.
6. `excluded = $true` excludes the package from **both** installation and uninstallation.
7. **Public exclusion is absolute.** A package is excluded publicly only when it must never be installed or has become incompatible with other packages. A private `excluded = $false` override of a publicly excluded package is a **configuration error** and stops processing before any package action.
8. A private exclusion of a publicly included package is allowed. A private-only package may be included or excluded.
9. A missing private file is allowed, but a missing public file or invalid definition is fatal.

Supported fields: `id` (required), `name`, `scope` (`machine`/`user`), `installerType`, `detectPath`, `excluded` (Boolean), `uninstallMethod`, `uninstallPath`, `cleanupPolicy` (`Preserve`/`Prompt`/`Remove`). The latter uninstall fields are reserved for validated future handlers; they do not authorize arbitrary script execution.

### Initial private configuration

```powershell
.\1-0b-create-private-config.ps1 -WhatIf
.\1-0b-create-private-config.ps1
```

Existing private files are **never overwritten**. The supplied template excludes `Anthropic.Claude` and adds `ShareX.ShareX`, `Ollama.Ollama`, and `ElementLabs.LMStudio` as included private-only packages.

## Execution

```powershell
.\1-install-dev-packages.ps1 -WhatIf
.\1-install-dev-packages.ps1 -Unattended -IfInstalled Update -WhatIf
.\1-uninstall-dev-packages.ps1 -PackageId Oven-sh.Bun -PerUser -WhatIf
.\1-uninstall-dev-packages.ps1 -PerUser -TargetSid '<current-user-SID>' -Execute -WhatIf
```

`-Execute` is required for removal, with explicit confirmation. Run user-scope uninstall in the affected user's **unelevated** session; run machine-scope uninstall elevated. The uninstall library only auto-executes validated MSI commands, WinGet registrations, or a narrowly scoped Bun fallback. Unreviewed EXE/PS1 uninstall commands are reported for manual review. No bulk deletion of user caches/configuration is performed.

**Operational caution:** Package IDs, scope support, native uninstall behaviour, and package-specific install handlers require validation on the target Windows host. Do not run unattended bulk changes before reviewing the merged inventory and performing `-WhatIf` tests.

## Excel package view

Open `CsDevPackageManager.xlsx` in desktop Excel, save a copy as `CsDevPackageManager.xlsm`, import `CsDevPackageManager.bas` into a standard VBA module, then run `LoadCsDevPackages`. The macro runs Windows PowerShell 5.1 to read the **same** PSD1 merger and loads its effective inventory into the `Packages` sheet. Columns begin with `Priority`, then `Source` (`Public`, `Private`, `Public+Private`). Matching overrides have a single row and retain public priority; private-only rows follow public rows. The workbook is a **read-only view** of PSD1. Sorting or editing Excel does not write back to PSD1; reorder the PSD1 array to change install order. Do not enable macros from untrusted sources.

## Testing checklist

- Parse PSD1 and verify the public-excluded/private-included conflict fails before installation.
- Confirm public ordering and private-only append ordering.
- Verify excluded entries are skipped by both entry points.
- Test `-WhatIf` without prompts or filesystem changes.
- Test non-admin per-user and elevated machine modes separately.
- Verify all package uninstall methods and exit codes against installed versions.
- Verify native uninstall results and residual PATH entries before cleanup.

The library functions in `CsLib.App-Install.ps1` v1.5.2 are reused unchanged; keep that file and the master include available under `_Include`.

## Related script-to-text export utility

`Copy-Scripts-to-Txt.ps1` is documented in the `_Install` main README (v0.2.7). It exports versioned `.ps1`, `.psd1` and `.cmd` copies for review or AI prompt attachments; it does not change package installation or merge logic. `Packages.psd1` should have a top-level `Version = 'X.Y.Z'` distinct from `SchemaVersion` to avoid the `v0.0.0` fallback.

Place a copy of `Copy-Scripts-to-Txt.lnk` in the desired folder and **leave its Start in property blank**. When launched from Windows File Explorer, the shortcut uses its containing folder as the working directory in the intended workflow. Running the shortcut clears existing files in that folder's `TXT` subfolder before exporting. See the main README for the target command and precautions.

## Machine-first policy and uninstall implementation notes

The following material was relocated from the installation README. It includes provisional classifications and historical checkpoints; these do **not** establish that current package handlers have been validated.

### Shared-workstation installation and removal (draft, v0.2.1)

- Prefer machine scope for shared tools where the publisher supports it; keep credentials and personal settings user-scoped.
- `1-0a-set-environment.ps1` currently documents user variables; its implementation needs review before changing machine/user scope. It was not supplied in this revision.
- `1-install-msys2.ps1` installs MSYS2 with WinGet and updates with pacman; `1-0c-install-pre-requisites.ps1` invokes it.
- `1-uninstall-dev-packages.ps1` inventories known packages by default; `-Execute` prompts before each WinGet uninstall. It does not enumerate all other users' private installs.
- Residual folders must be inventoried and explicitly approved for deletion; never automatically delete repositories, models, profiles, credentials or shared development directories.
- Update this README whenever an installation or maintenance script changes.


### Machine-first installation policy (draft checkpoint v0.2.2)

**Decision:** Provision and maintain development workstations with local administrator privileges. Run normal development and AI agents without elevation. For shared workstations, deploy application binaries and toolchains once for all users wherever supported. No automatic user-scope fallback is permitted. Machine installation does not imply that credentials, preferences or caches should be shared.

**Classification:** **M** = supported machine/all-users installation; **P** = shared portable deployment candidate; **U** = documented per-user installation only (exception, not approved automatically); **X** = unresolved support or validation. These are *target deployment methods*, not assertions about currently installed scope. An M or P designation still requires a clean-install and second-user acceptance test before approval. X blocks automated deployment. U requires an explicit exception.

#### Package assessment

| Package ID | Class | Evidence and implementation decision |
|---|:---:|---|
| `TortoiseGit.TortoiseGit` | M | Conventional system-integrated shell application; validate exact WinGet manifest and second-user shell extension. [WinGet manifest schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `Git.Git` | M | Workstation-wide Git CLI is the intended target; verify installer scope and system PATH. [WinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) |
| `Microsoft.PowerShell` | M | Prefer approved all-users installer; MSIX/installer transition needs explicit verification, not forced reinstall. [WinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) |
| `Microsoft.VisualStudioCode` | M | Publisher explicitly supplies System Setup for all users. [VS Code](https://code.visualstudio.com/docs/setup/windows) |
| `7zip.7zip` | M | Shared archiver target; verify system integration and selected installer manifest. [WinGet manifest schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `KeePassXCTeam.KeePassXC` | M | Shared application binaries; databases and secrets remain per-user. Verify selected installer. [WinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) |
| `WinMerge.WinMerge` | M | Shared comparison tool target; verify installer and second-user launch. [WinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) |
| `MSYS2.MSYS2` | M | Install to shared `C:\msys64`; update using `pacman`, never WinGet upgrade. [MSYS2 installer](https://www.msys2.org/docs/installer/) · [Updates](https://www.msys2.org/docs/updating/) |
| `OpenJS.NodeJS.LTS` | M | Shared Node runtime target; isolate writable global npm packages/caches. [npm installation guidance](https://docs.npmjs.com/downloading-and-installing-node-js-and-npm/) |
| `Anaconda.Anaconda3` | M | Publisher documents All Users deployment; protect base environment and separately control writable environments. [Anaconda multi-user](https://www.anaconda.com/docs/getting-started/advanced-install/multi-user) |
| `astral-sh.uv` | P | Publisher provides standalone binaries and custom install directory; separate binary location from cache/tool storage. [uv installer](https://docs.astral.sh/uv/reference/installer/) |
| `JohnMacFarlane.Pandoc` | M | Shared CLI target; verify manifest installer scope. [WinGet install](https://learn.microsoft.com/en-us/windows/package-manager/winget/install) |
| `Docker.DockerDesktop` | M | Publisher explicitly supports All Users installation, privileged helper and controlled group membership; licensing must be reviewed. [Docker permissions](https://docs.docker.com/desktop/setup/install/windows-permission-requirements/) |
| `Python.Python.3.14` | M | Python's traditional full Windows installer supports all users; validate the specific 3.14 WinGet manifest. [Python Windows](https://docs.python.org/3.13/using/windows.html) |
| `Oven-sh.Bun` | P | WinGet manifest distributes Bun as a portable executable; verify shared path and update strategy. [Bun manifest](https://github.com/microsoft/winget-pkgs/blob/master/manifests/o/Oven-sh/Bun/1.1.29/Oven-sh.Bun.installer.yaml) |
| `Rustlang.Rustup` | X | Rustup defaults to user home; `CARGO_HOME` and `RUSTUP_HOME` are configurable, but concurrent multi-user shared toolchain updates need validation. [rustup](https://rust-lang.github.io/rustup/installation/) |
| `Google.Antigravity` | X | No verified all-users installer behaviour in reviewed evidence; inspect current manifest and test. [WinGet schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `Anthropic.Claude` | X | Current all-users installer support not established; no fallback. [WinGet schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `Anthropic.ClaudeCode` | P | WinGet publishes portable `claude.exe`; shared binary candidate, but account authentication/configuration remains per-user. [Claude Code manifest](https://github.com/microsoft/winget-pkgs/blob/master/manifests/a/Anthropic/ClaudeCode/2.1.122/Anthropic.ClaudeCode.installer.yaml) |
| `MoonshotAI.Kimi` | X | Shared installer capability unverified; inspect current manifest. [WinGet schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `GitHub.Copilot` | P | This ID refers to Copilot CLI; WinGet distributes portable executable. [Copilot CLI manifest](https://github.com/microsoft/winget-pkgs/blob/master/manifests/g/GitHub/Copilot/v1.0.41/GitHub.Copilot.installer.yaml) |
| `GitHub.GitHubDesktop` | U | Publisher's managed MSI schedules installation into each user's directory on login; not a genuine all-users binary installation. Consider replacing tool or formally accepting exception. [GitHub Desktop](https://docs.github.com/desktop/getting-started-with-github-desktop/installing-github-desktop?platform=windows) |
| `ShareX.ShareX` | X | Exact all-users support not established in reviewed evidence; validate selected installer. [WinGet schema](https://github.com/microsoft/winget-pkgs/blob/master/doc/manifest/schema/1.9.0/installer.md) |
| `Ollama.Ollama` | X | Windows publisher installer defaults to user home; custom `/DIR` does not establish all-users registration or shared service support. [Ollama Windows](https://docs.ollama.com/windows) |
| `ElementLabs.LMStudio` | M | WinGet manifest provides `/allusers` option; validate current version and model-store isolation. [LM Studio manifest](https://github.com/microsoft/winget-pkgs/blob/master/manifests/e/ElementLabs/LMStudio/0.3.30/ElementLabs.LMStudio.installer.yaml) |

**Evidence limitation:** A documented installer mode or a historical WinGet manifest does not prove that the currently selected version supports the same mode. All entries require a manifest/version check before unattended deployment; the X entries have no supported deployment method selected yet.

#### Mandatory no-fallback checks

1. **Preflight:** Require elevated provisioning identity; record Windows user, machine, architecture, package ID, requested class, source and manifest version. Refuse U/X without explicit approved exception or resolution.
2. **Installer selection:** For M, inspect `winget show --id <ID> --exact --source winget` and the exact version's manifest for machine scope or a publisher-supported all-users installer. If no compatible installer exists, fail closed; do not omit `--scope machine` merely to make installation succeed.
3. **Existing installation:** Check `winget list` without scope and separately with `--scope machine` and `--scope user`. A user-scope match is a migration conflict, not a successful machine install. Do not auto-uninstall another user's software.
4. **Execution:** M uses an explicitly selected machine installer; P uses a versioned, hash-verified shared binary directory and machine PATH. Never retry failed machine install with `--scope user` or an unqualified install command.
5. **Post-install:** Verify executable resolution, file location, registration under HKLM where applicable, machine PATH, effective permissions, and launch from a separate standard-user account. Check that the elevated administrator's profile is not the only location containing binaries.
6. **Upgrade:** Discover the actual installed scope independently; `winget upgrade --scope` filters installed packages. Reject scope mismatches rather than converting scope silently. [Microsoft upgrade reference](https://learn.microsoft.com/en-us/windows/package-manager/winget/upgrade)
7. **Audit:** Record requested/actual class, installer ID/version/type, location, scope, validation results, exit code and exception approval. Failure or unknown outcome is a failed provisioning step.
8. **Data:** Keep per-user credentials and settings isolated. Shared caches/model stores require explicit ACLs, ownership, concurrency and cleanup rules. No broad recursive cleanup of user profiles or development repositories.

#### Open actions

- Validate every M/P against the **currently selected** WinGet manifest and a second non-admin account; resolve all X entries before automating them.
- Review `1-0a-set-environment.ps1` and its library before migrating environment variables; no environment-variable code has been changed by this policy checkpoint.
- Extend the uninstall tool to enumerate per-user installs safely and perform only approved residual cleanup; the existing tool is not complete.
- Do not treat this draft classification as an approved installation manifest.

#### Revision history

| Version | Date | Change |
|---|---|---|
| 0.2.2 | 2026-12-28 | Added machine-first policy, 25-package M/P/U/X provisional assessment, references and fail-closed installation checks. |

#### References

- **Authoritative:** Microsoft WinGet install/upgrade documentation; publisher installation guides for VS Code, Docker, Anaconda, Python, Rustup, uv, MSYS2, Ollama and GitHub Desktop; Microsoft WinGet manifests linked in the package assessment.
- **User-provided:** Existing package list from `1-0c-install-pre-requisites.ps1`; shared-workstation requirement, machine-first decision and README maintenance instruction.
- **Recommendations (not approved implementation):** M/P/U/X assignments and the no-fallback validation gates above.


### Uninstall script convention update (draft checkpoint v0.2.3)

`1-uninstall-dev-packages-v1.0.0.ps1` follows the standard PowerShell 5.1 template and loads `CsLib.All-Modules.ps1` using the managed include. It uses `LogInfo`, `LogWarning`, `LogError`, `LogException`, `Test-IsAdmin`, `Test-CommandAvailable`, `-Quiet`, `-WhatIf` and explicit confirmation before uninstall. Inventory is the default; `-Execute` requires elevation. No residual deletion or other-user removal is implemented. A dedicated test script is outstanding.

| Version | Date | Change |
|---|---|---|
| 0.2.3 | 2026-12-28 | Documented template-conformant uninstall rewrite, its scope and outstanding limitations. |


### Multi-user uninstall discovery (draft checkpoint v0.2.4)

`1-uninstall-dev-packages-v1.0.1.ps1` adds elevated inventory of HKLM uninstall registrations, each registered Windows user's HKU uninstall entries (temporarily loading accessible offline `NTUSER.DAT` hives and unloading them), and `Get-AppxPackage -AllUsers`. Output is explicitly labelled **CANDIDATE** because display-name matching cannot establish WinGet package identity. Offline hive failures and inaccessible profiles are logged; discovery is incomplete if they occur. No other-user uninstall or residual folder deletion is performed. `-Execute` continues to act only on packages visible in the current WinGet context with confirmation.

Sources: [Microsoft reg unload](https://learn.microsoft.com/en-us/windows-server/administration/windows-commands/reg-unload); [Get-AppxPackage](https://learn.microsoft.com/en-us/powershell/module/appx/get-appxpackage?view=windowsserver2025-ps).

| Version | Date | Change |
|---|---|---|
| 0.2.4 | 2026-12-28 | Added multi-user inventory scope, limitations and safeguards. |


### Safe cross-user uninstall execution (draft checkpoint v0.2.5)

`1-uninstall-dev-packages-v1.0.2.ps1` retains administrator multi-user discovery and adds an **opt-in per-user execution mode**. Each affected user runs the script in their own **unelevated interactive Windows session**, with `-PerUser -Execute -TargetSid <their-SID> [-PackageId <exact-ID>]`. The script verifies that the SID matches the current Windows token, requires per-package confirmation, and passes `--scope user` to WinGet. Machine removal uses `--scope machine` and requires elevation. No credentials, SYSTEM impersonation, cross-user process injection, unattended execution, or deletion of residual folders. This is a coordinated cross-user workflow, not an administrator-triggered remote uninstall.

Source: [Microsoft WinGet uninstall scope](https://learn.microsoft.com/en-us/windows/package-manager/winget/uninstall).

| Version | Date | Change |
|---|---|---|
| 0.2.5 | 2026-12-28 | Documented per-user SID-guarded uninstall workflow. |

## Revision history

| Version | Date | Change |
|---|---|---|
| 1.1.0 | 2026-12-28 | Consolidated machine-first package assessments, shared-workstation rules and uninstall checkpoints from installation guide. |
