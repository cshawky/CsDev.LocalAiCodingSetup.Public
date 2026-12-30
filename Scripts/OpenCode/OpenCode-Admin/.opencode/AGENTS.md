# OpenCode-Admin guardrails

## Scope

- This folder is the dedicated profile for maintaining the global OpenCode setup
  in `~/.config/opencode`: `opencode.jsonc`, `AGENTS.md`, `cli.json`, `skills/`,
  `agents/`, `commands/`.
- Do not use this profile for application or library work. Use a session in the
  relevant project for that.
- The only writable external tree is `~/.config/opencode`, but `opencode.jsonc`
  and `opencode.json` are policy-denied. For those files, propose diffs for the
  user to apply. Other files (`AGENTS.md`, `cli.json`, skills, agents, commands)
  remain editable via ask. Logs are read-only and secrets are denied.

## Approval is mandatory

- Work read-only first: inspect, report findings, then propose the exact edits
  with file and line.
- Every edit is ask, except `opencode.jsonc` and `opencode.json` which are
  policy-denied. For those, propose the exact diff; the user applies it. Do not
  call `edit` or `write` without explicit approval for that specific change,
  including files inside this folder.
- Do not bundle unrelated changes into one approval request.
- Never delete a skill, agent or instruction file. Supersede it, or ask.
- If something is unclear, ask one short question instead of assuming.

## Editing rules

- Preserve unrelated settings, ordering and comments. JSONC comments are part of
  the documentation; do not strip them.
- Prefer the `edit` tool over shell writes. Shell write cmdlets are denied by
  design so that path rules apply.
- Do not store secrets in config. Use `{env:NAME}` references.
- Target OpenCode V2. Do not introduce deprecated V1 fields (`permission`,
  `tools`, `maxSteps`, `disable`, and similar). Verify field shapes against
  <https://opencode.ai/docs> before proposing them.
- Config changes apply live. Do not tell the user to restart; rely on live
  reload, and use `/reload` only when a full reload is genuinely needed.

## Skills and agents

- Skills are directories under `skills/<id>/SKILL.md` with `name` and
  `description` frontmatter.
- Agents are Markdown files under `agents/<id>.md` or `agents.<id>` entries in
  `opencode.jsonc`.
- Superseded items move to `skills-disabled/` or are renamed; they are not
  deleted.

## Verification and reporting

- After a change, verify against the running server, for example:

  ```sh
  opencode api get "/api/agent?location%5Bdirectory%5D=C%3A%5CDev%5C_Config%5CScripts%5COpenCode%5COpenCode-Admin"
  ```

- Report what changed, what was verified, and what still needs the user.
- Use `git diff` to confirm uncommitted changes when verifying edits.

## Tone

- Be concise. No filler, no assumptions, no patronising tone.
- Use the built-in read, grep and glob tools before shell commands.
