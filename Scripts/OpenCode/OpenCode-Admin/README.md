# OpenCode-Admin

Isolated OpenCode profile for maintaining the global setup in `~/.config/opencode`
(`opencode.jsonc`, `AGENTS.md`, `cli.json`, `skills/`, `agents/`, `commands/`).

## Why a separate folder

OpenCode merges configuration from the filesystem root down to the folder the
session was started in. A config in a child folder is never picked up from a
parent or sibling, so this profile is active only when OpenCode is deliberately
started here.

```mermaid
flowchart TD
  root["C:\\"] --> dev["C:\\Dev"]
  dev --> cfg["C:\\Dev\\_Config"]
  cfg --> scripts["Scripts"]
  scripts --> oc["OpenCode"]
  oc --> admin["OpenCode-Admin (this folder)"]

  admin -. "opencode.jsonc + AGENTS.md" .-> profile["Admin agent and permissions"]

  startHere["Session started in OpenCode-Admin"] --> profile
  startElsewhere["Session started in Temp, VS, _Config or any other project"] --> normal["Normal profile only"]
```

OpenCode ties a project to the enclosing Git root. This folder sits inside the
`_Config` repository, so the project is `C:\Dev\_Config` even when the session
Location is this folder. Starting a session here still loads this folder's
`opencode.jsonc`, because configuration is resolved from the Location. To make
it a project in its own right, move it outside `_Config` or give it its own
repository; a subfolder of an existing repository cannot be a separate project
root.

## How to use it

1. Start OpenCode with this folder as the location (desktop app workspace,
   terminal in this folder, or a shortcut targeting it).
2. `default_agent` is `opencode-admin`, so new sessions start in that agent.
3. Do all normal coding in the relevant project, not here.
4. Verify the profile is active:

   ```sh
   opencode api get "/api/agent?location%5Bdirectory%5D=C%3A%5CDev%5C_Config%5CScripts%5COpenCode%5COpenCode-Admin"
   ```

   `opencode-admin` should be in the list.

## Files

| File | Purpose |
| --- | --- |
| `opencode.jsonc` | Agent definition, default agent and permissions for this profile. |
| `AGENTS.md` | Guardrails and working instructions for the agent. |
| `README.md` | This document. |

## Permissions at a glance

| Area | Access |
| --- | --- |
| `~/.config/opencode/*.jsonc`, `*.json` | read; **edit policy-denied** (agent proposes diffs) |
| `~/.config/opencode` (other: `AGENTS.md`, `cli.json`, skills, agents, commands) | read; edit asks |
| `~/.local/share/opencode/log` | read |
| `~/.local/share/opencode` (other) | no edit |
| This folder `AGENTS.md`, `README.md` | read; edit asks |
| This folder `.opencode/opencode.jsonc` | read; edit asks |
| Secrets: `*.env*`, `*.pem`, `*.key`, `*auth.json*`, `*/service*.json` | deny |
| Shell | read-only inspection; write cmdlets, `git push`, `git reset` deny |
| Web | `opencode.ai` allowed; any other fetch asks; search asks |
| Browser tools | deny |

Global `opencode.jsonc` and `opencode.json` are policy-denied: the agent proposes
diffs for the user to apply. Other files (`AGENTS.md`, skills, agents) ask, so
the agent cannot widen permissions without approval. This profile's own files
also ask. Note that V2 edit resources for files inside the Location are relative
paths, not absolute paths, which is why the rules name `opencode.jsonc` and not
a drive path.

Other project files fall back to the global rules. In this setup the global
config also has `{ "action": "edit", "resource": "*", "effect": "ask" }`.

Choose **Allow once** for these edits. V2 keeps saved approvals as a fallback
layer, and an "always" reply to an edit can persist a broad `edit *` allow that
would bypass the `ask` rules.

### Why web access asks

`webfetch` allows `https://opencode.ai/*` because verifying V2 settings is the
profile's only routine web need. Every other URL asks: a fetched page is
untrusted input that can carry prompt-injection text, and a URL can leak data in
its path or query string. `websearch` asks for the same reason and because
maintaining this config does not need search. Both stay `ask` rather than
`deny` so a specific, approved lookup is still possible.
