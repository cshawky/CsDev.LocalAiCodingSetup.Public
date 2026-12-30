# Claude Code Development Environment Setup

I have noticed Claude and Copilot are installing all over the place and version updates are regular.

I am trying to capture various releases in my C:\Dev\Agents folder with some success.

# Latest Design being drafted in [Claude Code Settings Research](ClaudeCodeSettingsResearch.md)

![Claude File Locations Aug 2026](ClaudeLocationsAug2026.png)



## AnthropicClaude (Claude Desktop)

winget install --id Anthropic.Claude --Scope user  --exact --accept-source-agreements

Installs to:

- %LocalAppData%\AnthropicClaude
- %HOMEPATH%\AppData\Local\AnthropicClaude

Contains:

- Executables: Claude.exe, Update.exe - hook
- app.ico
- packages
- app-version = actual application code

## Claude Code

Run ```0-remove-claude-code-completely.ps1``` to completely remove Claude Code from your computer if a clean install is warranted.
Claude Desktop is not impacted.

winget install --id Anthropic.ClaudeCode --Scope user  --exact --accept-source-agreements

Installs to:
Winget install: ```%HOMEPATH%\AppData\Local\Microsoft\WinGet\Packages\Anthropic.ClaudeCode_Microsoft.Winget.Source_8wekyb3d8bbwe```

After install and reboot, ```claude.exe``` is on the path.

BEFORE you run claude.exe first setup these environment variables:

```Powershell
# OmniRoute endpoint and key (replace the placeholders)
$omniRouteUrl = "http://localhost:20128"          # your OmniRoute base URL
$omniRouteKey = "YOUR_OMNIROUTE_KEY"              # your OmniRoute API key

# Save as user-level environment variables
[Environment]::SetEnvironmentVariable("ANTHROPIC_BASE_URL", $omniRouteUrl, "User")
[Environment]::SetEnvironmentVariable("ANTHROPIC_AUTH_TOKEN", $omniRouteKey, "User")

# Also set them in the current session so you can test immediately
$env:ANTHROPIC_BASE_URL   = $omniRouteUrl
$env:ANTHROPIC_AUTH_TOKEN = $omniRouteKey

# Check they are set
[Environment]::GetEnvironmentVariable("ANTHROPIC_BASE_URL", "User")
```

### First start

 Select login method:
   1. Claude account with subscription · Pro, Max, Team, or Enterprise
   2. Anthropic Console account · API usage billing
 > 3. 3rd-party platform · Amazon Bedrock, Microsoft Foundry, Google Vertex AI

Option 3 is the only option not tied to Anthropic.

 Using 3rd-party platforms

   1. Amazon Bedrock · interactive setup
 > 2. Microsoft Foundry · opens docs
   3. Google Vertex AI · interactive setup
   4. Go back

 Foundry: https://code.claude.com/docs/en/microsoft-foundry

```markdown
What the three options mean

Claude account with subscription (Pro, Max, Team, Enterprise): You sign in with a claude.ai plan and usage is included in that subscription. This is for people paying Anthropic a monthly fee. It’s the one you’d pick if you wanted to use Anthropic’s own Claude models without any API setup.
Anthropic Console account (API usage billing): You create an API key at Anthropic’s console and pay per token. Anthropic still hosts the models, so this doesn’t help with your employer’s models.
3rd-party platform (Amazon Bedrock, Microsoft Foundry, Google Vertex AI): Claude Code sends requests to a cloud provider you already have access to, and authentication and billing go through that provider. Claude Code’s setup is documented for Microsoft Foundry, which runs on Azure.

Which applies to your employer’s setup

If your company has Claude models deployed in Azure AI Foundry (Microsoft Foundry): Use option 3 and follow Anthropic’s Foundry guide. You need an Azure subscription with Foundry access and deployments for the Claude models. You then set CLAUDE_CODE_USE_FOUNDRY=1 and the other Foundry environment variables listed in that guide. Authentication can use an API key or your Azure sign-in (Entra ID). With Azure sign-in, the /logout command won’t be available, which is expected.
If your models are on Azure Databricks: Option 3 doesn’t cover Databricks directly. Claude Code’s built-in provider support is limited to Bedrock, Vertex AI, and Foundry. To use Databricks endpoints, you’d normally need a gateway or proxy that accepts Anthropic’s API format and forwards requests to Databricks. You’d point Claude Code at it with ANTHROPIC_BASE_URL and a token. I couldn’t confirm the current Databricks-specific steps from Anthropic’s docs, so check with your platform team or Databricks’ documentation before relying on this.

Update 18 Oct 2026. Refer to
Non-Claude models (such as GPT or Llama-family models) also need that kind of gateway. Claude Code is built around Claude models, so results with other models may be uneven, especially for tool use and long coding tasks.

Recommended next steps

Ask your platform or cloud team two things: which model endpoints are provisioned, and whether they’re Claude models in Foundry or other models in Databricks.
If they’re Claude models in Foundry, pick option 3, then Microsoft Foundry, and follow the setup guide.
If they’re Databricks or non-Claude models, ask whether they have an Anthropic-compatible gateway. If not, that’s the piece to request.
Confirm your employer’s policy on using AI coding tools with company code before you start.
```

- %HOMEPATH%\.local\bin

# Claude Desktop & Claude Code — Environment Variables

Source: https://code.claude.com/docs/en/env-vars (Claude Code, authoritative, 150+ vars total — this file covers the ones most relevant to a dev setup). Claude Desktop app itself has no equivalent env-var system.

## Claude Desktop — how config actually works
Claude Desktop is a GUI app, not a CLI, so it doesn't read shell env vars for its own behavior. It's configured instead via a JSON file:
- Windows: `%APPDATA%\Claude\claude_desktop_config.json`
- macOS: `~/Library/Application Support/Claude/claude_desktop_config.json`

The only place "environment variables" show up is inside that file's `mcpServers` block — you explicitly pass env vars (e.g. API keys) to each local MCP server process you configure, because Desktop launches MCP servers in an isolated environment with no access to your shell or system env:

```json
{
  "mcpServers": {
    "my-server": {
      "command": "python",
      "args": ["path/to/server.py"],
      "env": { "API_KEY": "your-key", "DEBUG": "true" }
    }
  }
}
```
So for Desktop: there's no global list to explain — it's per-MCP-server, defined by you in this file.

## Claude Code — real env var system
Claude Code (CLI) reads shell env vars at launch, and/or `env` block entries in a `settings.json` (`~/.claude/settings.json` = you, all projects; `.claude/settings.json` = project, shared; `.claude/settings.local.json` = you, this project only, gitignored; managed settings = org-wide). Settings-file values win over shell values for the same var. Full list: https://code.claude.com/docs/en/env-vars

### Authentication / provider routing
| Variable | Purpose |
|---|---|
| `ANTHROPIC_API_KEY` | Pay-as-you-go API key auth; overrides your Pro/Max/Team/Enterprise subscription when set |
| `ANTHROPIC_AUTH_TOKEN` | Custom Authorization bearer token |
| `ANTHROPIC_BASE_URL` | Point at a proxy/gateway instead of api.anthropic.com |
| `ANTHROPIC_PROFILE` | Named auth profile from `ant auth login` |
| `ANTHROPIC_ORGANIZATION_ID` / `ANTHROPIC_FEDERATION_RULE_ID` | Workload Identity Federation |
| `ANTHROPIC_AWS_*`, `AWS_BEARER_TOKEN_BEDROCK` | Claude on AWS / Bedrock auth & routing |
| `ANTHROPIC_VERTEX_*` | Google Cloud Agent Platform (Vertex) config |
| `ANTHROPIC_FOUNDRY_*` | Microsoft Foundry auth & endpoint |

### Model selection
| Variable | Purpose |
|---|---|
| `ANTHROPIC_MODEL` | Model for the current session (overrides `/model` picker default) |
| `ANTHROPIC_DEFAULT_MODEL` | Default model for new sessions (v2.1.236+) |
| `ANTHROPIC_DEFAULT_{OPUS,SONNET,HAIKU,FABLE}_MODEL` | What the `opus`/`sonnet`/`haiku`/`fable` aliases resolve to |
| `ANTHROPIC_DEFAULT_*_MODEL_{NAME,DESCRIPTION,SUPPORTED_CAPABILITIES}` | Display customization for pinned models in the `/model` picker |
| `ANTHROPIC_CUSTOM_MODEL_OPTION*` | Add a non-standard/gateway model as a selectable entry |
| `ANTHROPIC_SMALL_FAST_MODEL` | Deprecated — Haiku-class model for background tasks |

### Timeouts / limits
| Variable | Purpose |
|---|---|
| `API_TIMEOUT_MS` | API request timeout (default 600000ms/10min) |
| `API_FORCE_IDLE_TIMEOUT` | Controls the 5-min streaming idle-abort timeout |
| `BASH_DEFAULT_TIMEOUT_MS` / `BASH_MAX_TIMEOUT_MS` | Bash tool command timeouts |
| `BASH_MAX_OUTPUT_LENGTH` | Chars of bash output read back (default 30000) |

### Behavior / feature toggles (selection — many more exist)
| Variable | Purpose |
|---|---|
| `CLAUDECODE` | Set to `1` in any subprocess Claude Code spawns — use to detect "running inside Claude Code" |
| `CLAUDE_CODE_CHILD_SESSION` | Set to `1` specifically for direct tool/hook subprocesses (not MCP servers) |
| `CLAUDE_CODE_AUTO_CONNECT_IDE` | Force/prevent auto-connect to a supported IDE's terminal |
| `CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC` | Cuts non-essential network calls (telemetry, artifacts, etc.) |
| `DISABLE_TELEMETRY` / `DISABLE_ERROR_REPORTING` | Opt out of usage/error telemetry |
| `CLAUDE_AUTOCOMPACT_PCT_OVERRIDE` / `CLAUDE_CODE_AUTO_COMPACT_WINDOW` | Tune when auto-compaction of context kicks in |
| `CLAUDE_CODE_CERT_STORE` | Which CA cert sources to trust for TLS (`bundled,system` default) |
| `CLAUDE_CODE_ACCESSIBILITY` / `CLAUDE_AX_*` | Screen-reader / accessibility rendering behavior |
| `CLAUDE_BASH_MAINTAIN_PROJECT_WORKING_DIR` | Reset cwd after each Bash/PowerShell tool call |
| `CLAUDE_AGENT_SDK_*` | SDK-only: disable built-in subagents, MCP tool-name prefixing |

### On/off value convention
Most toggle vars accept `1`/`true` to enable, `0`/`false` to disable (any casing). A handful (`CLAUDE_CODE_DISABLE_NONESSENTIAL_TRAFFIC`, `DISABLE_TELEMETRY`, `DISABLE_ERROR_REPORTING`, `CLAUDE_CODE_TMUX_TRUECOLOR`, `FALLBACK_FOR_ALL_PRIMARY_MODELS`, `IS_DEMO`) instead just check "is this var set at all" — any non-empty value (even `0`) turns the behavior on; unset/empty turns it off.

## Notes for your setup
- Given you're syncing config across machines (see [[local-ai-model-setup]] area notes), the ones most relevant to you are `ANTHROPIC_BASE_URL` (if you ever route Claude Code through a local proxy alongside your Colibri/Ollama/LM Studio setup) and the settings-file `env` block, which is the portable way to carry these across your synced `C:\Dev` layout instead of per-machine shell exports.
- Full authoritative table (150+ vars incl. OpenTelemetry, MCP tool search, SSH/remote, hooks, statusline, etc.): https://code.claude.com/docs/en/env-vars

