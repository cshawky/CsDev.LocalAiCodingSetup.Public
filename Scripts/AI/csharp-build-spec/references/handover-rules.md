# OpenCode Handover and Revision Rules

**Version:** 0.1.1 | **Updated:** 2026-12-30

- The primary deliverable is one downloadable Markdown specification; produce separate attachments only when necessary for an unambiguous build.
- Default new specification filename: `[Project].BuildSpec.0.1.0.md` if no filename or version is supplied. Treat it as a draft, not approved.
- For revisions, use the latest user-designated authoritative file as the baseline. Preserve its exact filename and capitalization, changing only its version number. Never overwrite an existing revision.
- Use MAJOR.MINOR.PATCH: PATCH for checkpoints, MINOR for user-agreed milestones, MAJOR only after explicit user-approved finalisation following manual review. Do not increment merely to generate a first draft.
- Preserve manual edits, decisions, relevant history and attachments unless explicitly asked to remove them. Record material changes in revision history.
- Name every attachment in the specification and specify whether it is an input, contract or acceptance-test asset. Never silently invent existing files or repositories.
- Keep the handover provider-agnostic where possible; OpenCode is the executor, not the model provider. Do not assume direct provider access, internet access or authorization to run commands.
- Deliver files for manual saving; do not claim to write to OneDrive, GitHub or a local path unless the action actually succeeded.
- Match the download link label exactly to the generated filename. Do not prepend explanatory words to the label.
