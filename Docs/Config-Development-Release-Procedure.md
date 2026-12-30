| Field | Value |
|---|---|
| Author | CShawky |
| Generated with | Microsoft 365 Copilot |
| Reviewers | CShawky, An other |
| Last Updated | 2026-12-30 |
| Version | 0.1.0 |
| Status | Draft checkpoint, for manual review, untested |

# Development Configuration `_Config` Release Procedure

## 1. Objective and agreed boundaries

- Maintain the **private development repository** at `C:\Dev\_Config`. Do **not** introduce branching into its workflow.
- Maintain the **public release repository** at `C:\Dev\_Config.Public`, corresponding to `cshawky/CsDev.LocalAiCodingSetup.Public`.
- Retain `C:\Dev\_Config` as the normal active configuration on the development computer. Other computers install the public repository at `C:\Dev\_Config`.
- Continue using UltraCompare for **manual, selective** transfers from private to public. Git does not automatically transfer between these independent repositories.
- Use **public `main`** for released material and a **temporary `release/<version>` branch** for each release candidate. No permanent `develop` branch is required initially.
- Use machine setup `1-0a-set-environment.ps1` for persistent defaults. Use `1-0b-manage-config-environment.ps1` **only** to launch a process-local public test shell. Both require Windows validation.

## 2. Architecture

```mermaid
---
config:
  layout: dagre
---
flowchart LR
  A[Private repo: C:\Dev\_Config] -->|Manual UltraCompare transfer| B[Public repo: release branch]
  B -->|Review and test| C[Public repo: main]
  C -->|Clone or install| D[Other machines: C:\Dev\_Config]
  style A fill:lightblue,color:black
  style B fill:khaki,color:black
  style C fill:lightgreen,color:black
```

**Key distinction:** A filesystem folder is not a Git branch. Switching a branch changes the checked-out contents of `C:\Dev\_Config.Public`, not the private folder. Switching environment variables is a separate operation.

## 3. One-time setup (public repository only)

Run in **Windows PowerShell 5.1**, after confirming the public working tree is clean and that `origin` points to the intended public GitHub repository.

```powershell
Set-Location 'C:\Dev\_Config.Public'
git rev-parse --show-toplevel
git remote -v
git status --short --branch
git branch -a
```

**Stop if** the root or remote is unexpected, there are uncommitted changes, or the current branch is not `main`. Resolve those conditions before continuing.

```powershell
git fetch origin
git switch main
git pull --ff-only origin main
```

Keep `main` as the public default branch. Recommended: configure GitHub branch protection/rulesets for `main` requiring a pull request before merging, where available. Do not configure automatic deployment from temporary release branches.

## 4. Release procedure

### A. Start a release candidate

Choose a version consistent with the project's actual release scheme. Example: `release/v1.2.0` (illustrative only).

```powershell
Set-Location 'C:\Dev\_Config.Public'
git status --short --branch
git switch main
git pull --ff-only origin main
git switch -c release/v1.2.0
```

Confirm the branch before transferring any files:

```powershell
git branch --show-current
git rev-parse --show-toplevel
```

### B. Transfer and inspect

1. In UltraCompare, compare `C:\Dev\_Config` (private) with `C:\Dev\_Config.Public` (public).
2. Copy **only approved public-safe files** from private to public. Review secrets, credentials, tokens, private URLs, machine-specific values and excluded files. Inspect new files as well as changed files.
3. Confirm changes using:

```powershell
git status --short
git diff --check
git diff --stat
git diff
```

4. Review untracked files (`git status --short`); `git diff` alone does not show them. Stage selectively with `git add -- <paths>` rather than `git add -A` unless the entire change set has been reviewed.
5. Inspect the staged change (`git diff --cached --check` and `git diff --cached`) before committing.

```powershell
git commit -m "Prepare public release v1.2.0"
git push -u origin release/v1.2.0
```

### C. Pre-release verification

- Check the public branch, Git root, and remote before running any scripts or coding agents.
- Run release tests against **the public checkout**. Prefer a dedicated PowerShell session launched with process-local `CSDEV_*` values pointing to `C:\Dev\_Config.Public`; do not change the persistent user environment for ordinary release tests.
- Launch editors and agents **from that session**, with the public folder as their workspace. Verify the workspace root and Git branch independently; environment variables alone are not proof of write target.
- Confirm the public setup still installs correctly at the intended consumer path `C:\Dev\_Config`. Testing only under `_Config.Public` is insufficient because hard-coded paths may go unnoticed. Use a disposable test environment or controlled isolated installation for this check.
- Record the test outcome and any corrections on the release branch. **Do not merge if checks fail.**

**Implementation status:** `TestPublic` is implemented in v0.1.7 but not Windows-tested. Process-local variables do not isolate filesystem, registry, services or package changes.

### D. Publish

1. On GitHub, open a pull request from `release/v1.2.0` **into `main`**.
2. Review the exact public diff and ensure no private information is included.
3. Merge only after pre-release checks pass. A pull request provides an explicit review gate; the release branch does not become public `main` until merged.
4. Optionally create an annotated release tag on the merged `main` commit and a GitHub Release, using the approved version number.
5. Update the local public checkout:

```powershell
Set-Location 'C:\Dev\_Config.Public'
git switch main
git pull --ff-only origin main
git status --short --branch
```

6. After confirming merge and clean state, delete the local temporary branch with `git branch -d release/v1.2.0`. Delete the remote release branch through GitHub after confirming it is no longer needed. Never delete `main`.

## 5. Daily operating controls

| Context | Expected state | Control |
|---|---|---|
| Normal development | `C:\Dev\_Config` | Persistent `CSDEV_CONFIG` points here; agents write only in this repo. |
| Release preparation | `C:\Dev\_Config.Public`, `release/<version>` | Verify Git root, branch and remote before any copy, commit or agent action. |
| Public pre-release test | Isolated session pointing to public checkout | Clearly label terminal; inspect environment and workspace; close after testing. |
| Released public checkout | `C:\Dev\_Config.Public`, `main` | No direct development commits to `main`. |

**Suggested session checks:**

```powershell
$env:CSDEV_CONFIG
git rev-parse --show-toplevel
git branch --show-current
git status --short --branch
```

**Agent rule:** Before changing files, state the workspace root and Git branch; never infer authorisation from `CSDEV_CONFIG`. Default to private development; treat the public checkout as read-only except during an explicitly authorised release operation.

## 5A. Machine setup and public-test operation

**File naming and promotion:** Downloaded review candidates carry a version suffix for traceable review. After manual review and testing, approved script contents are pasted into the stable, unversioned repository files. All operating instructions, README links and agent references use the stable filenames, not the review artifact names. This engineering conversation checkpoint itself remains versioned; the published repository procedure is `config-development-release-procedure.md`.


| Task | Script / command | Effect |
|---|---|---|
| Preview setup | `1-0a-set-environment.ps1 -WhatIf` | Read-only preflight and proposed machine/user changes; elevated session required. |
| Apply setup | `1-0a-set-environment.ps1` | Machine-scoped `CSDEV_*`, machine PATH, cleanup of the **elevated account's** user overrides and recognized legacy user PATH entries. Requires confirmation. |
| Test public | `1-0b-manage-config-environment.ps1 -Action TestPublic` | Child PowerShell process with `CSDEV_CONFIG=C:\Dev\_Config.Public` and `CSDEV_TESTPUBLIC=True`; no persistent changes. |
| Regression checks | `Test.Set-CsDevEnvironment.ps1` | Parser, source checks and guarded child-process test; no machine mutation tests. |

**Setup safeguards:** The main script validates paths, registry access and elevation before writing; saves a timestamped JSON backup in `ProgramData\CsDev\EnvironmentBackups`; and attempts rollback if a subsequent mutation fails. Rollback is best-effort, not transactionally guaranteed. Review backup and identity before accepting the change.

**Account scope:** Running elevated under separate administrator credentials cleans the administrator account's user variables, not the standard developer's. Other users' profiles are not modified. A separate, deliberately user-context cleanup procedure is still needed for those accounts. The script does not remove arbitrary unknown `CSDEV_*` variables or unrelated PATH entries.

**Public-test guard:** The main script refuses execution when `CSDEV_TESTPUBLIC=True` is present in its **process** environment. This flag is set only in the test shell and inherited child processes. It does not protect unrelated elevated sessions. Close the test shell to return to normal operation.

**Test coverage and limitations:** `Test.Set-CsDevEnvironment.ps1` reports PASS/FAIL/SKIP. Source checks do not prove runtime behaviour. Full machine writes, multi-user cleanup, real PATH handling and failure-injection rollback require a disposable or backed-up Windows 11 test machine. Windows PowerShell 5.1 integration testing has not been performed.

**Deployment sequence:** (1) Back up environment and repositories; (2) run regression checks; (3) run setup `-WhatIf` as the intended elevated identity; (4) inspect affected account and PATH; (5) apply in a disposable environment; (6) validate fresh terminals and public-test inheritance; (7) only then use on the development machine.

## 6. Risks and outstanding work

| Item | Status / required action |
|---|---|
| Two-directory layout | Chosen for development machine; migration from `_Config.Private` to `_Config` must preserve Git history, uncommitted changes and local configuration. Do not rename/delete folders without verifying their contents and repository identities. |
| Public branch model | Proposed: `main` + temporary `release/*`; no branching on private repo. Confirm after first release trial. |
| Environment manager | v0.1.7 is TestPublic-only; runtime and child-process inheritance unverified. |
| Release testing | Verify both `_Config.Public` workspace operation and consumer installation at `_Config`; not yet demonstrated. |
| Public information boundary | Manual UltraCompare transfer and staged-diff review required every release. |
| GitHub configuration | Current rules, remotes, branch protection and release automation not independently inspected. |
| Recovery | Back up local repositories and environment settings before migration; define and test rollback separately. |

## 7. Revision history

| Version | Date | Change |
|---|---|---|
| 0.1.0 | 2026-12-30 | Initial draft |

## References

### Authoritative technical references

- [Git: git-switch](https://git-scm.com/docs/git-switch) (branch creation and switching).
- [GitHub: Managing branches](https://docs.github.com/articles/creating-and-deleting-branches-within-your-repository?authuser=0) (creating and deleting branches).

### Model-derived recommendations

- Two-folder development layout, temporary release branches, release review gates and process-isolated testing. These are proposed operating controls, not verified existing configurations.
