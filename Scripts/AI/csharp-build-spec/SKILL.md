---
name: csharp-build-spec
description: create, refine, split into verifiable tasks, or review c#/.net framework/wpf build specifications for handover to opencode. use for c# application planning, architecture and acceptance criteria, not implementation or engineering conversation notes.
---
# C# Build Spec

**Version:** 0.1.1 | **Updated:** 2026-12-30

## Job and boundary
Produce a concise, independently usable Markdown implementation specification for OpenCode. Plan only: do not implement, invoke OpenCode, change repositories or deploy. Do not turn the task into a record of the chat session; that belongs to engineering-notes.

## Defaults unless overridden
Visual Studio 2026; .NET Framework 4.8; C#; WPF with MVVM; Windows only. These are project defaults, not claims of current compatibility or suitability. Confirm against project constraints and authoritative documentation where material.

## Workflow
1. Determine the objective, input requirements, existing source files/repositories and target environment. Ask at most three focused blocking questions in one message; otherwise proceed with clearly marked assumptions.
2. Examine user-supplied materials and, when accessible and relevant, read-only OneDrive/SharePoint and GitHub sources. Never imply a repository, source, standard or dependency was inspected unless actually accessed. If unavailable, identify the gap. Do not expose confidential tenant content in public searches.
3. Verify material engineering claims against authoritative technical documentation and applicable project standards. Cite actual source titles/links and versions where available. Distinguish VERIFIED, ASSUMPTION, RECOMMENDATION and OPEN DECISION.
4. Plan a simple architecture with minimal projects and dependencies. Justify each dependency and why the framework alone is insufficient. Keep tasks ordered, independently verifiable, and small enough for one OpenCode coding-agent session. Define testable acceptance criteria and explicit blocking decisions.
5. Write the specification using [references/spec-template.md](references/spec-template.md). Create supporting handover attachments only when necessary to remove ambiguity, such as interface contracts, configuration schemas or test fixtures. Do not generate implementation code beyond interface signatures or short disambiguating snippets.
6. Apply [references/review-checklist.md](references/review-checklist.md) and correct failures before delivery. Apply [references/handover-rules.md](references/handover-rules.md) to file naming, revisions and packaging.
7. Deliver the actual downloadable versioned Markdown specification and any necessary attachments. Do not merely print an outline. Identify outstanding blockers and what remains unverified.

## Review mode
If supplied an existing specification for review, do not rewrite it unless requested. Report checklist failures, their location and a one-line corrective action each. Preserve user edits and existing content when revisions are requested.

## Identity and security
Never embed the user's full personal name in generated skill content, specifications, templates, examples or metadata. Use `CShawky` for GitHub/technical attribution or `Chris` when a personal name is needed. Do not include credentials, tokens, internal paths or private source material in public-facing handovers unless expressly authorized. Do not push, commit or modify repositories.

## Style
Write for an experienced engineer with limited reading time. Prioritize decisions, risks, ordered tasks and acceptance checks; no embellishment or unmarked guesses.
