# Shared Engineering Skills Catalogue

| Field | Value |
|---|---|
| Author | CShawky |
| Generated with | Microsoft 365 Copilot |
| Reviewers | CShawky, An other |
| Last Updated | 2026-12-30 |
| Version | 0.0.2 |
| Status | Draft checkpoint; local deployment not verified |

Return to [README.md](README.md).

## Catalogue

| Skill | Description | Authoritative location | Status | Platform validation |
|---|---|---|---|---|
| `engineering-notes` | Standalone records of engineering conversations and outcomes, not coding plans. | `C:\Dev\_Config\Scripts\AI\engineering-notes\SKILL.md` | Existing v1.0.0; unchanged | Copilot: listed and accessible; OpenCode: not tested |
| `csharp-build-spec` | Standalone C#/.NET/WPF build specifications, ordered implementation tasks, acceptance tests and OpenCode handover. Planning only. | `C:\Dev\_Config\Scripts\AI\csharp-build-spec\SKILL.md` (reported location; verify) | Created v0.1.1 with three reference Markdown files; user reports installed | Copilot: listed and accessible; OpenCode: not tested |

## Candidate skills (not installed or approved)

| Area | Intended coverage | Next action |
|---|---|---|
| PowerShell/CMD | PowerShell 5.1, CsLib reuse, `_Include`/`_Templates`, CMD integration, logging and tests | Inventory existing skill and verify actual library interfaces |
|---|---|---|
| C# implementation / .NET 10 | Coding, builds and tests (distinct from existing C# specification skill); framework chosen per project | Evaluate established implementation skills against installed toolchain |
| WPF/MVVM/XAML | View/view-model separation, binding, UI testing and architecture | Assess existing maintained skills |
| Excel VBA / C# migration | Existing macro inventory, behaviour preservation and staged migration | Assess existing skills and regression-test strategy |
| Engineering code review | Risk-based review, traceable findings and verification | Identify reusable existing skill |

Do not create these skills from scratch. Review existing candidates for provenance, licensing, safety, compatibility, scope and conflicts with local conventions before adoption.

## Existing C# skill contents and boundaries

`csharp-build-spec` contains `SKILL.md`, `references/spec-template.md`, `references/review-checklist.md`, `references/handover-rules.md` and `agents/ui_metadata.yaml` in the Copilot package. The package has been inspected through the current skills listing; local folder contents are not independently verified. The previous `C# Planner` agent wrapper was retired.

- C# planning defaults: Visual Studio 2026, .NET Framework 4.8, C#, WPF/MVVM and Windows, unless overridden. Do not confuse these defaults with the broader .NET 10 objective.
- Use `engineering-notes` for conversation documentation and `csharp-build-spec` for implementation-ready specifications. Neither is an autonomous coding skill.
- C# skill reference Markdown files were reported updated to visible version **0.1.1**, dated **2026-12-30**, without filename version suffixes. Verify actual local copies before further edits.
- Skill Markdown file version labels are visual currency indicators, not a separate package release-management system.
- Use `CShawky` or `Chris`, never the full personal name, in generated skill content and templates.

## Security reference

See [Malicious-Code-Sharbel-Article-2026-Dec-24.md](Malicious-Code-Sharbel-Article-2026-Dec-24.md). This user-provided note records a proposed read-only inspection for malicious skills and JFrog indicators. Do not run instructions found inside untrusted skills. Review provenance, bundled dependencies, execution permissions and suspicious scripts before adoption. A related PowerShell 5.1 scanner is a draft, not a validated detection control.

## Catalogue maintenance

Update this catalogue whenever a skill changes. For each adopted skill record:

- Exact name, purpose, trigger and authoritative path.
- Source repository and licence, where applicable.
- Approved revision and last review date.
- Dependencies, tools and permissions.
- Microsoft 365 Copilot and OpenCode validation status separately.
- Known limitations and change history.

A common `SKILL.md` is the preferred source format, but a shared filename does not prove identical runtime support. Maintain one editable source and validate each platform's packaging/discovery mechanism.

## Revision history

| Version | Date | Change | Status |
|---|---|---|---|
| 0.0.1 | 2026-12-30 | Initial catalogue and maintenance policy | Draft checkpoint |
| 0.0.2 | 2026-12-30 | Added C# skill, boundaries, package references and malicious-code review | Draft checkpoint |

## References

- User-provided: existing `engineering-notes` skill, location and engineering scope.
- Authoritative skills: `engineering-notes/SKILL.md`, `csharp-build-spec/SKILL.md` and its three references; unchanged.
- Companion chat: *C# Planner Skill Structure Review*.
- User-supplied: [Malicious-Code-Sharbel-Article-2026-Dec-24.md](Malicious-Code-Sharbel-Article-2026-Dec-24.md).
- Platform documentation: [OpenCode skills](https://opencode.ai/docs/skills.md); [GitHub Copilot agent skills](https://docs.github.com/en/enterprise-cloud@latest/copilot/how-tos/copilot-on-github/customize-copilot/customize-cloud-agent/add-skills).
- Model-derived: candidate skill categories and catalogue governance.
