# CsDev Installation and Maintenance

**Version:** 0.3.0 | **Updated:** 2026-12-28 | **Status:** Draft; validate scripts on target host

[Repository overview](../../README.md) | [Package management](./README_Packages.md) | [Development history](../../Docs/Development-History.md)

## Quick installation

1. Review and run [`0-0-quick-setup.cmd`](./0-0-quick-setup.cmd) from an elevated Windows Command Prompt on the network-connected provisioning workstation.
2. Default root is `C:\Dev`; change `CSDEV_DRV` in the batch file if necessary (alternate drives are not confirmed tested).
3. Bootstrap installs PowerShell and Git, clones `_Config`, enables the documented PowerShell execution policy and launches the setup sequence.
4. Review the output and logs under `<Dev>\Temp\Log`; do not assume success solely because a command was invoked.

For package selection, overrides and machine/user installation policy, use [README_Packages.md](./README_Packages.md).

## Prerequisites and boundaries

- Windows host with WinGet and administrator privileges for machine provisioning; ordinary development should run unelevated.
- Initial acquisition requires internet connectivity. Offline deployment and upgrades require separately staged and validated installers.
- Public `_Config` contains no intended secrets; keep credentials, tokens and private settings outside this repository.
- On shared machines, prefer machine-wide tools where verified and supported; do not silently fall back to user installs.

## Installation script reference



This folder (`_Config\Scripts\_Install`) contains scripts for setup and maintenance of my development environment. The structure of this environment is described in detail in
[_Config/README.md](../../README.md)

### Quick start (new computer)

Run `0-0-quick-setup.cmd`. To change the drive, edit `CSDEV_DRV` in that file first.

### Scripts, in order

| Script | Purpose | In quick setup |
|---|---|---|
| `0-0-quick-setup.cmd` | Install PowerShell and Git, clone `_Config`, run `0-1` and `0-2` | Start here |
| `0-1-allow-powershell.cmd` | Allow local PowerShell scripts (RemoteSigned) | Yes |
| `0-2-install-all.ps1` | Run `1-0a`, `1-0c` and `1-0d` | Yes |
| `1-0a-set-environment.ps1` | Set `CSDEV_*` user variables and PATH | Yes |
| `1-0c-install-pre-requisites.ps1` | Install applications with winget (elevates); check Visual Studio C++ | Yes |
| `1-0d-clone-repos.ps1` | Clone or pull the standard repos; offers to run `2-1` | Yes |
| `1-0e-clone-repos-private-template.ps1` | Clone or pull the private repos | No |
| `1-1-create-config-tool-links.ps1` | Junction tool config folders into `_Private`; close the applications first | No |
| `2-0-create-dev-structure.cmd` | Launch `2-1` | No |
| `2-1-create-dev-structure.ps1` | Create the Dev folder layout | Offered by `1-0d` |
| `3-1-configure-anaconda-navigator.ps1` | Create the `colibri` conda environment, after installing Anaconda | No |

### Other

| Script | Purpose |
|---|---|
| `Check-NodeSetup.ps1` | Check or install Node.js, npm and pnpm |
| `Install-OmniRoute.ps1` | Install or update OmniRoute (npm global) |
| `create-tree-markdown.ps1` | Write a folder tree to `structure.md` |
| `Copy-Scripts-to-Txt.ps1` | Export versioned `.ps1`, `.psd1` and `.cmd` files to a `TXT` subfolder of the launch working directory |
| `Test.Set-CsDevEnvironment.ps1` | Read-only checks of the results of `1-0a` |

The `.ps1` scripts that use the library support `-Quiet`. Most support `-WhatIf`; `1-0c` does not. Logs are written to `<Dev>\Temp\Log\<script>.log`.



## Maintenance and troubleshooting

- Review installation logs and script exit codes before retrying.
- Use `-WhatIf` where implemented; it is not supported by every installer.
- Do not delete private repositories, user profiles, model stores or credentials as generic cleanup.
- For package updates, uninstall and shared-workstation scope rules, see [package management](./README_Packages.md).
- A script blocked by execution policy may carry `Zone.Identifier`; only unblock trusted, reviewed source. The shared library contains a targeted retry path for security-blocked component loads, but it is not a substitute for source verification.

## Script-to-text export

### Shortcut workflow (v1.1.3)

`Copy-Scripts-to-Txt.ps1` (v1.1.3) is a maintenance utility stored under `_Config\Scripts\_Install`. Create a Windows shortcut (`Copy-Scripts-to-Txt.lnk`) and **copy the shortcut into each folder where text exports are needed**. Do not copy the PowerShell script itself.

Shortcut properties for a folder such as `C:\Dev\_Config\Scripts\_Include`:

- **Target:** `powershell.exe -NoProfile -File "C:\Dev\_Config\Scripts\_Install\Copy-Scripts-to-Txt.ps1"`
- **Start in:** *(leave blank)*

**Important:** Leave **Start in** blank. When launched from Windows File Explorer, the copied shortcut uses its containing folder as the working directory (as verified in the intended workflow). The script uses `(Get-Location).ProviderPath`, not `$PSScriptRoot`, to select the source and `TXT` destination. Other launch methods may supply a different working directory; verify it before use because existing `TXT` files are deleted.

Operation:

1. Create `TXT` if absent; delete existing **files** directly within `TXT` (subdirectories are retained).
2. Copy `.ps1`, `.psd1` and `.cmd` files from the working directory only; originals are unchanged.
3. Name each export `<BaseName>-v<Major.Minor.Patch>.<extension>.txt`, for example `CsLib.All-Modules-v2.0.9.ps1.txt`.
4. Read `.ps1` version from `$CsLibVersion` or `.NOTES` `Version:`, `.cmd` from `SET VERSION=` or `rem Version:`, and `.psd1` from top-level `Version = 'X.Y.Z'` (distinct from `SchemaVersion`).
5. If version information is missing, export as `v0.0.0`, log and count the warning, and return nonzero status. On nonzero exit, the interactive shortcut console waits for Enter so errors can be read. `-WhatIf` previews actions without copying or deleting.

**Security:** `TXT` export is intended for reviewed source files before attachment to AI prompts. Review for credentials, tokens, internal endpoints and other sensitive information before sharing. The shortcut is not part of quick setup or package installation.

| Version | Date | Change |
|---|---|---|
| 0.2.6 | 2026-12-28 | Documented versioned text export utility and shortcut workflow. |
| 0.2.7 | 2026-12-28 | Corrected shortcut guidance: leave **Start in** blank for Explorer copy-and-run workflow. |


## Revision history

| Version | Date | Change |
|---|---|---|
| 0.3.0 | 2026-12-28 | Moved architecture to root README, package policy to package guide, retained operational script inventory and TXT shortcut workflow. |

Earlier installation policy and uninstall checkpoints are retained in the package guide or the original revision, not repeated here.
