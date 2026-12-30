# Claude Desktop and Claude Code machine policy

| Metadata | Value |
|---|---|
| Author | CShawky |
| Generated with | Microsoft 365 Copilot |
| Reviewers | CShawky, An other |
| Last Updated | 2026-12-30 |
| Version | 0.0.1 |
| Status | Initial draft based on first pass of registry key values available |

## Purpose and baseline

Configure machine-wide restrictions for Claude Desktop and Claude Code using Windows PowerShell 5.1 and the standard `..\_Include\CsLib.All-Modules.ps1` library. This is a new policy artifact, not a revision of an existing deployed policy. The user reported Claude Desktop MSIX package `Claude_20.10192.0.0_x64__pzs8sxrjxfjjc` and that neither policy registry key currently exists.

> `1-install-claude-code.ps1` and `0-remove-claude-code-completely.ps1` aim to perform a manual installation to avoid windows store. The Claude installation package may have changed since those scripts were written.
After running the removal script, review and run `Set-ClaudeMachinePolicy.ps1` to implement a few safety restrictions on Claude Desktop. This is an alpha release. See below for some background information.

## Implemented decisions

| Surface | Policy | Effect |
|---|---|---|
| Desktop | `HKLM\SOFTWARE\Policies\Claude` | Disable built-in updates, extensions, extension directory, local dev MCP, local Cowork VM, computer use, quick write |
| Code | `C:\Program Files\ClaudeCode\managed-settings.json` | Disable updates, telemetry, error reporting and nonessential traffic; disable auto mode, Remote Control and Claude.ai connectors; require manual permissions and working-directory file-tool boundaries |
| CsLib | `..\_Include\CsLib.All-Modules.ps1` | Standard logging, `Test-IsAdmin`, `RunAsAdmin`, `EnsureDirectory`, `LogException` |
| Safety | `-WhatIf`, `-Quiet`, backup, JSON merge | Preview; preserve unrelated Code settings; backup existing policies before writing |

The script **does not** disable Claude Code in Desktop because doing so would remove a workflow without an explicit requirement. It does not set a login organisation UUID, because none was supplied.

## Important exclusions and risks

1. **Desktop telemetry:** `disableEssentialTelemetry`, `disableNonessentialTelemetry`, and `disableNonessentialServices` are documented for Desktop third-party inference deployments, not verified for this standard personal-account MSIX. They are deliberately not asserted as effective or written blindly. This is an **unmet portion** of the requested telemetry control until deployment mode and version are verified.
2. **Store servicing:** `disableAutoUpdates` controls the Desktop updater, not necessarily Microsoft Store/MSIX servicing. The machine-wide Store `AutoDownload=2` policy is excluded because it affects all Store apps.
3. **No egress guarantee:** Neither the environment variables nor Claude permission rules prevent all outbound traffic, including inference, other processes, MCP servers, or remotely activated built-in checks. Independent default-deny VM/firewall policy is required.
4. **Existing Code policy:** Script merges existing top-level JSON keys and existing `env`/`permissions` properties, but deliberately overwrites conflicting named security settings. Review any pre-existing policy and backup.
5. **Elevation identity:** `RunAsAdmin` can relaunch under a different account on a managed PC; only HKLM and Program Files are targeted, not HKCU or user-profile settings.
6. **Deployment compatibility:** The installed Desktop version and CLI version must be checked against supported keys. Registry presence and JSON syntax are not evidence of runtime enforcement.
7. **Execution status:** Script was authored and statically inspected, not executed against Windows PowerShell 5.1, Windows registry, Claude Desktop or Claude Code. No policies were changed on the user's machine.

## Validation and acceptance

1. Run the review script with `-WhatIf`; confirm intended targets and no changes.
2. Inspect any existing `managed-settings.json` before running without `-WhatIf`.
3. Run elevated, restart Desktop and Code.
4. Verify `HKLM\SOFTWARE\Policies\Claude` values, and `claude /status` lists enterprise managed settings (file); run `claude doctor` for updater status.
5. Test blocked tools, MCP servers, remote control and update commands; capture actual outbound traffic through the approved gateway/firewall.
6. Independently assess Store update mechanism and Desktop telemetry before claiming full containment.

## Revision history

| Version | Date | Change |
|---|---|---|
| 0.0.1 | 2026-12-30 | Initial checkpoint: machine policy script, scope, evidence, limitations and test criteria |

## References

### Authoritative vendor sources

- [Anthropic: Enterprise configuration for Claude Desktop](https://support.claude.com/en/articles/12622667-enterprise-configuration-for-claude-desktop)
- [Anthropic: Deploy Claude Desktop for Windows](https://support.claude.com/en/articles/12622703-deploy-claude-desktop-for-windows)
- [Anthropic: Claude Code managed settings](https://code.claude.com/docs/en/managed-settings)
- [Anthropic: Claude Code environment variables](https://code.claude.com/docs/en/env-vars)
- [Anthropic: Claude Code settings reference](https://code.claude.com/docs/en/settings-reference)
- [Anthropic: Claude Code setup and update controls](https://code.claude.com/docs/en/setup)
- [Anthropic: Desktop third-party inference telemetry](https://claude.com/docs/third-party/claude-desktop/telemetry)
- [Microsoft: MSIX and Store Group Policy](https://learn.microsoft.com/en-us/windows/msix/group-policy-msix)

### User-provided information

- Claude Desktop package `20.10192.0.0` in `C:\Program Files\WindowsApps`.
- CsLib standard include, logging, elevation and Windows PowerShell 5.1 conventions from the user's scripts and library reference.

### Model-derived recommendations

- Exclude machine-wide Store policy, require external egress controls, retain Desktop Code access, and validate all policy effects before deployment.
