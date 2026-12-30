# CsDev environment configuration

**Version:** 0.1.0 | **Updated:** 2026-12-30 | **Status:** Draft; validate scripts on target host

This folder contains the **machine-wide environment setup**, the **isolated public-release test launcher**, and the **associated regression test**. It is separate from software/package installation in `Scripts\_Install`.

## File naming convention

Version-suffixed script files are **review artifacts**. After review and testing, their contents are pasted into the stable, unversioned script files. Repository documentation and links always use those stable filenames. The published procedure also uses a stable filename; its versioned checkpoints remain separate review artifacts.

## Location and files

Install this README and the scripts together in `C:\Dev\_Config\Scripts\_Config`.

| File | Purpose |
|---|---|
| `1-0a-set-environment.ps1` | Establish machine-scoped `CSDEV_*` defaults and machine PATH; clean recognized overrides for the account running the script. |
| `1-0b-manage-config-environment.ps1` | Launch a **process-local** test shell for `C:\Dev\_Config.Public`. Does not change persistent environment settings. |
| `Test.Set-CsDevEnvironment.ps1` | Read-only regression checks for the setup script, with PASS/FAIL/SKIP reporting. |
| `README.md` | This operating guide. |

The scripts load `..\_Include\CsLib.All-Modules.ps1` relative to their own location. They do not require `CSDEV_INCLUDE` to be configured before starting.

## Environment model

| Context | Config directory | Environment scope |
|---|---|---|
| Normal development | `C:\Dev\_Config` | Machine defaults |
| Public release preparation | `C:\Dev\_Config.Public` | Git `release/*` branch |
| Public testing | `C:\Dev\_Config.Public` | Temporary PowerShell process only |
| Other computers | `C:\Dev\_Config` | Standard machine installation |

The private and public directories are separate Git working trees. UltraCompare transfers are manual. The public repository uses `main` for approved releases and temporary `release/*` branches for release preparation.

## Recommended operating sequence

Run these commands from `C:\Dev\_Config\Scripts\_Config` in **Windows PowerShell 5.1**.

1. **Run the regression test (non-destructive):**

   ```powershell
   .\Test.Set-CsDevEnvironment.ps1
   ```

2. **Preview machine setup** in an elevated PowerShell session:

   ```powershell
   .\1-0a-set-environment.ps1 -WhatIf
   ```

3. **Review** the elevated account, intended base path, user overrides and PATH changes. Only after validating on a disposable or backed-up Windows machine, apply:

   ```powershell
   .\1-0a-set-environment.ps1
   ```

4. **Prepare a public release** in the public Git checkout, using a temporary `release/*` branch. Review files transferred from the private repository before committing.

5. **Launch public testing** from a normal PowerShell session:

   ```powershell
   .\1-0b-manage-config-environment.ps1 -Action TestPublic
   ```

   The new shell sets `CSDEV_TESTPUBLIC=True` and points `CSDEV_CONFIG` to `C:\Dev\_Config.Public`. Check the displayed Git root, branch and remote before starting editors or agents. Close the shell to exit test mode.

## Safety and limitations

- **Elevated identity matters:** Machine setup removes user overrides only for the Windows account running the elevated process. If separate administrator credentials are used, the standard user's overrides are **not** removed. Other profiles require separate user-context remediation.
- **Backups:** The main script saves a timestamped JSON backup under `%ProgramData%\CsDev\EnvironmentBackups` before changes and attempts rollback after an unexpected failure. Rollback is best-effort and must be verified.
- **PATH:** The main script removes recognized legacy CsDev script-folder entries from the machine and executing user's PATH, preserving unrelated entries. Review changes before accepting.
- **Test guard:** The main setup refuses to run when `CSDEV_TESTPUBLIC=True` is present in its process. An unrelated elevated process may not inherit this flag; it is not a system-wide lock.
- **Isolation:** Process-local variables do not isolate filesystem, registry, services or package modifications. Use a disposable environment for installation and other system-changing release tests.
- **Verification:** The scripts have not yet been runtime-validated against your deployed CsLib on Windows PowerShell 5.1. Regression checks do not certify machine mutations or multi-user behaviour.

## Documentation

The detailed maintainer workflow, public Git branching and release procedure are recorded in:

[`../../Docs/config-development-release-procedure.md`](../../Docs/config-development-release-procedure.md)

Keep this README and the linked procedure aligned when script behaviour changes; do not add version suffixes to repository filenames or links.
