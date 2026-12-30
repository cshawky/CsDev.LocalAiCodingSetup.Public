# Task: Enrich OmniRoute documentation index with verified summaries + lookup metadata

## Context

- Repo root: `C:\Dev\Servers\OmniRoute\repo`
- Existing index file: `C:\Dev\Temp\omniroute-index-prompt.md`
- The index currently lists ~214 markdown files (excludes `docs\i18n` and `docs\changelog`)
  organized into 13 categories (Getting Started, Guides, Architecture, Providers, Routing,
  Compression, Frameworks & Integrations, Security, Reference, Ops/Deployment, Skills, Plans,
  Repo meta/misc), each with a `vscode://file/...` link and a one-line summary.
- The current one-line summaries were written from file titles/headings and file size only —
  NOT from reading full file content. They need to be verified and improved.

## Goal

Rewrite `omniroute-index-prompt.md` so it has, for every one of the ~214 documents:

1. A **verified human summary** (2-3 sentences, written after actually reading the file)
2. A **lookup metadata block** optimized for matching a user's natural-language question to
   the right file(s)

Do not remove or break the existing `vscode://file/...` links or the category structure —
extend it.

## Required per-document format

Keep documents grouped under their existing category headings (in the current TOC order).
For each document, use this exact structure:

```markdown
### [DOCNAME.md](vscode://file/ABSOLUTE_PATH)
**Summary:** 2-3 sentence human-readable summary of what this document actually covers,
written after reading it in full (or, for very large files >800 lines, after reading the
full table of contents/headings plus a representative sample of sections).

**Metadata:**
- tags: comma-separated topic tags (domain-level, e.g. `routing, cost, providers`)
- keywords: comma-separated terms/synonyms a user might type that do NOT appear in the
  title or summary verbatim — this is the most important field, optimize hard for recall
- answers: 3-5 example natural-language questions this document actually answers, as a
  user would phrase them (not restated titles)
- related: other filenames in this index that are commonly needed alongside this one
  (cross-references, "see also" links in the doc itself, or logical pairings like a
  getting-started guide + its technical reference)
- size: line count (carry over from the existing index / file stat — do not re-derive by hand)
```

Example (fully worked, matching the FREE-TIERS-GUIDE.md file already read in this project):

```markdown
### [FREE-TIERS-GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/FREE-TIERS-GUIDE.md)
**Summary:** Explains what "free tier" means across OmniRoute's 351-provider catalog —
recurring/keyless access, signup credits, and limited promos — and shows how to stack
multiple free providers for broader fallback coverage. Includes the current audited totals
(~1.51B tokens/month recurring) and a glossary for reading catalog flags like `NOAUTH`,
`hasFree`, and `tos: avoid`.

**Metadata:**
- tags: free-tier, cost, providers, quota, onboarding
- keywords: no credit card, free AI access, hasFree, NOAUTH, recurring-uncapped, KYC,
  signup grant, stacking providers, token pool, discontinued providers
- answers: "is [provider] free to use", "how do I get free AI with no credit card",
  "what happens when my free quota runs out", "how many free tokens can I get per month",
  "what does NOAUTH mean in the provider catalog"
- related: FREE_TIERS.md, PROVIDERS-GUIDE.md, AUTO-COMBO-GUIDE.md, FREE_PROVIDER_RANKINGS.md
- size: 219 lines
```

## Execution plan

1. **Read the existing index first** (`C:\Dev\Temp\omniroute-index-prompt.md`) to get the
   current file list, categories, and links — this is your authoritative list of which 214
   files to process and in what order/grouping. Do not rediscover the file list by re-walking
   the repo; use what's in the index (the user may have manually edited it).

2. **Process one category at a time**, in this order (small categories first to validate the
   approach before the big ones):
   - Plans (2 files)
   - Getting Started (5 files — already have prior human-reviewed summaries as reference)
   - Providers (8 files)
   - Routing (7 files)
   - Compression (7 files)
   - Security (14 files)
   - Ops / Deployment (~18 files)
   - Architecture (13 files)
   - Guides (24 files)
   - Frameworks & Integrations (26 files)
   - Reference (11 files)
   - Skills (~44 files — these are short "Overview" docs, can move fast)
   - Repo meta / misc (~25 files)

3. **For each file in a category:**
   - Open and read it in full. For files over ~800 lines (e.g. `ENVIRONMENT.md`,
     `API_REFERENCE.md`, `CHANGELOG.md`, `USER_GUIDE.md`), read the full heading structure
     first (grep for `^#`), then sample enough sections to write an accurate summary and
     extract real keywords — do not fabricate content for sections you didn't read.
   - Write the Summary from actual content, not from the filename or old summary.
   - Extract Metadata by looking for: terms of art used in the doc that a newcomer wouldn't
     guess from the title; explicit cross-references to other docs in this repo (relative
     links like `../routing/AUTO-COMBO.md`); the actual questions a support person would need
     this doc to answer.
   - Do NOT invent features, numbers, or claims not present in the source file.

4. **After each category is complete**, write/update `omniroute-index-prompt.md` with that
   category's finished entries (use incremental edits, not one giant rewrite at the end) so
   progress is checkpointed and diffable via git if the repo is under version control.

5. **Keep the file's existing preamble** (purpose statement, TOC, "Usage" closing section) —
   update the TOC only if category names change, and update the closing note to say the
   summaries are now verified against full file content rather than headings-only.

6. **Flag anomalies as you go** rather than silently fixing them: if a file is empty, a stub,
   duplicate content of another file, clearly outdated (references a deprecated feature,
   old version numbers inconsistent with the rest of the repo), or contradicts another doc,
   add a one-line `**Note:**` under that entry instead of guessing which is correct.

## Constraints

- Do not modify any file under `docs\i18n` or `docs\changelog` (excluded, same as original
  inventory).
- Do not modify, create or delete any files outside of C:\Dev\Temp
- Do not modify the source documentation files themselves — only `omniroute-index-prompt.md`.
- Keep links in the `vscode://file/...` format already used in the index — do not switch to
  `file:///` or relative paths.
- Preserve the category grouping and TOC anchors already in the file so external links to
  `#security` etc. still work.
- Keep the "Summary" prose readable by a human; keep "Metadata" dense/keyword-heavy —
  don't blend the two styles together.

## Deliverable

An updated `C:\Dev\Temp\omniroute-index-prompt.md` where all ~214 entries have both a
content-verified Summary and a Metadata block, organized under the existing category
structure, checkpointed incrementally as each category completes.

## Suggested Claude Code invocation

Paste this whole file as your prompt, or reference it directly, e.g.:

```
claude "Read and execute the plan in claude-code-omniroute-index-plan.md exactly as written.
Work through categories in the specified order, checkpointing the index file after each
category. Ask me before starting if anything in the plan is ambiguous, otherwise proceed
autonomously."
```
