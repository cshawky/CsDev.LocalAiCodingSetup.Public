# Claude Desktop security controls: Umber Finch incident

| Metadata | Value |
|---|---|
| Author | CShawky |
| Generated with | Microsoft 365 Copilot |
| Reviewers | CShawky, An other |
| Last Updated | 2026-12-30 |
| Version | 0.0.1 |
| Status | Draft for manual review |

## Purpose

Record the December 2026 **Umber Finch** device-inspection incident and its implications for the machine-level Claude Desktop and Claude Code policy. This README accompanies the proposed `Set-ClaudeMachinePolicy.ps1` and the separate engineering notes. The policy is a **risk-reduction measure**, not proof that Claude cannot transmit information.

## Incident summary

In December 2026, independent researchers examining Claude Desktop discovered an undocumented, encrypted component named `resources/umber-finch.bin`. Anthropic acknowledged that it had deployed a limited anti-fraud test intended to identify account farms and unauthorised resale of Claude access. It subsequently disabled the experiment and removed the component from updated Windows and macOS builds. [1][2][3]

| Item | Reported finding |
|---|---|
| Test period | 15–27 December 2026 (Anthropic statement) |
| Scope | Fewer than 10% of eligible Free, Pro, Max and Ultra accounts; Team, Enterprise, API and terminal Claude Code excluded according to Anthropic |
| Module | `umber-finch.bin`, approximately 256 KB, encrypted in the application package |
| Examined Windows build | `20.3155.1` |
| Offline capability | 153 native system queries, producing a report with 136 fields |
| Live observation | One captured exchange reported a smaller set of requested checks and an encrypted report; **not evidence that all 136 fields were transmitted** |
| Remediation | Module reportedly removed in Windows/macOS build `20.3155.2`; test disabled server-side |
| Data disposition | Anthropic says it is deleting data collected by the experiment, subject to legally required retention |

Sources: [1][2][3][4].

### Information the module could inspect

Researchers' offline analysis identified device and hardware identifiers (including TPM public keys), operating-system and user-account information, security controls (Defender, BitLocker and Secure Boot), network settings and listening ports, VPN/proxy and virtual-machine indicators, loaded modules and environment variables, plus **counts** of keyboard and mouse events. No evidence was reported of recording actual typed characters. [1][4]

### How activation worked

The encrypted component was packaged locally. Following sign-in, an eligible client could request a server-issued device-check grant and requested checks, decrypt the module in memory, run system inspections and return an encrypted payload. This matters because **blocking automatic application updates would not prevent activation of functionality already installed**. The presence of the binary alone does not prove the device was scanned. [1][4]

## Evidence boundaries

**Confirmed or directly documented**

- The module and device-check mechanism existed; Anthropic acknowledged the anti-fraud experiment. [1][2]
- Offline reverse engineering demonstrated broad inspection capabilities. [1][4]
- Anthropic states the test has stopped and data deletion is underway. [2][3]

**Not established**

- Whether a particular workstation was scanned or which fields were sent from it.
- Whether every possible offline field was collected from any production account.
- That chats, documents or actual keystrokes were taken by this component; Anthropic says they were not. [2]
- That removing Umber Finch removes every other telemetry or device-identification mechanism.

The label **spyware** reflects criticism of undisclosed inspection and collection. It is not evidence of arbitrary remote command execution or credential theft. [1][3]

## Local installation and policy relevance

The user's reported Windows installation is MSIX package `Claude_20.10192.0.0_x64__pzs8sxrjxfjjc` under `C:\Program Files\WindowsApps`. Its version is not sufficient evidence that Umber Finch is absent. The package contents and effective behaviour have not been independently verified on that machine.

The proposed machine policy:

- Disables **Claude Desktop's built-in** automatic updates and several optional local integrations via `HKLM\SOFTWARE\Policies\Claude`. [5]
- Uses `C:\Program Files\ClaudeCode\managed-settings.json` to restrict Claude Code updates, optional telemetry and agent permissions. [6][7]
- Does **not** claim to disable standard Claude Desktop telemetry: Anthropic's `disableEssentialTelemetry` and `disableNonessentialTelemetry` documentation is specific to third-party inference deployments. [8]
- Does **not** block Microsoft Store/MSIX servicing, inference requests, MCP subprocess egress or other network paths. Store-wide update policy would affect unrelated apps. [9]

## Recommended operating controls

1. Establish and record installed versions, package contents and hashes before changing them.
2. Apply machine policy only after reviewing the script with `-WhatIf` and testing on Windows PowerShell 5.1.
3. Verify Claude Code's effective managed settings with `/status` and updater status with `claude doctor`.
4. Use **independent default-deny VM/network egress** for agent processes; application preferences are not an exfiltration boundary.
5. Restrict filesystem access and MCP integrations through OS permissions and managed settings, not just prompts or `Read` deny rules.
6. Review new releases for security fixes before manually approving upgrades. Avoid retaining a vulnerable build solely to prevent automatic changes.
7. Monitor actual network connections and preserve evidence before uninstalling or replacing a potentially affected package.

## Outstanding verification

- Determine whether this specific MSIX package contains `umber-finch.bin` without changing WindowsApps ownership or ACLs.
- Establish whether Claude Desktop's own updater, Store servicing, or both update this installation.
- Determine whether the standard Desktop app exposes a supported telemetry-off policy.
- Verify outbound network activity with and without machine policies; no claim of zero telemetry is currently justified.

## Revision history

| Version | Date | Changes |
|---|---|---|
| 0.0.1 | 2026-12-30 | Initial incident record, security implications, controls and evidence limitations |

## References

### Independent investigation and reporting

1. [BleepingComputer, 28 Dec 2026: Anthropic removes Claude app system scanner](https://www.bleepingcomputer.com/news/security/anthropic-removes-claude-app-system-scanner-after-backlash/)
2. [BleepingComputer, 29 Dec 2026: Anthropic confirms affected-account scope and deletion](https://www.bleepingcomputer.com/news/security/anthropic-says-hidden-claude-code-data-collector-impacts-10-percent-of-users/)
3. [Cybernews, updated 29 Dec 2026: Anthropic's explanation and privacy concerns](https://cybernews.com/security/anthropic-claude-desktop-umber-finch-tracking/)
4. [Public technical questions and links to LiteLoaderCC teardown, GitHub issue #121066](https://github.com/anthropics/claude-code/issues/121066)

### Authoritative vendor documentation

5. [Anthropic: Enterprise configuration for Claude Desktop](https://support.claude.com/en/articles/12622667-enterprise-configuration-for-claude-desktop)
6. [Anthropic: Deploy Claude Code managed settings](https://code.claude.com/docs/en/managed-settings)
7. [Anthropic: Claude Code environment variables](https://code.claude.com/docs/en/env-vars)
8. [Anthropic: Third-party inference Desktop telemetry](https://claude.com/docs/third-party/claude-desktop/telemetry)
9. [Microsoft: Group Policy and MSIX packaged applications](https://learn.microsoft.com/en-us/windows/msix/group-policy-msix)

### User-provided information

- Claude Desktop MSIX package version and installation path, supplied in this conversation.

### Model-derived recommendations

- Independent VM/network containment, release approval, preservation of forensic evidence and validation of actual egress before asserting a control is effective.
