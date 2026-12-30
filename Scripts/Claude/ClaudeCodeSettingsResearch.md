# ClaudeCode Settings Research

This document captures snippets of information gathered with Claude Desktop whilst formulating a better environment setup.

[https://code.claude.com/docs: Explore the .claude directory - Claude Code Docs](https://code.claude.com/docs/en/claude-directory#ce-claude-json)

[https://code.claude.com/docs: All settings - Claude Code Docs](https://code.claude.com/docs/en/settings-reference#global-config-settings)

The top section of this document records notes of good outcomes to implement or implemented. These should be documented in the main [README.md](README.md) file.

## Agreed Implementation Notes

Strongly preferred main development path ```$CSDEV_BASE = C:\Dev``` where models are likely to be spread across multiple paths like ```D:\Dev\Models```, ```E:\Dev\Models```, ```E:\Dev\Models```.  $CSDEV_BASE should not be a UNC path (network drive) as the scripts use Folder Junctions, not Symbolic links for stronger linking. Symbolic links are used for files regardless.

```~/.claude.json``` Never moved. Consider custom scripts later if info needs extraction such as MCP configuration.

```powershell
# Default Location C:\Dev\Agents\ClaudeHome for convenience - dev info in one place
$env:CLAUDE_CONFIG_DIR = (Join-Path $env:CSDEV_BASE "Agents\ClaudeHome")
```

Authored Config in ```$PrivatePath = C:\Dev\_Private\blah```

Setup Tools and maintenance scripts in ```$ConfigPath = C:\Dev\_~_Config\Scripts\blah```

**Public and Private split example**

```txt
_Config\Scripts\ClaudeCode\          (public)
  Install-ClaudeCodeConfig.ps1       idempotent: creates dirs, links, env vars
  templates\                         settings.json, CLAUDE.md, profile.ps1 with placeholders
  README.md
_Private\Claude\                     (private repo)
  user\                              the real CLAUDE.md, settings.json, skills, agents...
  profiles\                          home.ps1, work.ps1, local.ps1 (no secrets)
  omniroute\                         router config, secrets stripped
```

## Claude Desktop Sonnet 5.5 Medium 11 Oct 2026
We have a substantial setup for development but ClaudeCode still lives in ~/.claude not synchronised or backed up.

### Prompt
[Explore the .claude directory - Claude Code Docs](https://code.claude.com/docs/en/claude-directory#ce-claude-json)
Previously we have discussed and created scripts to us symbolic links on windows 11 to redirect claude configuration to a public and private repository so I can manage all of my claude configuration across multiple computers. In the docs there is CLAUDE_CONFIG_DIR environment variable. I should point this to the ~Private repository location. Moving CLAUDE_CODE_TMPDIR to C:\Dev\Temp might be useful.
I have completed a full cleanup and fresh install of claude code. It is yet to be run for configuration.
I have fine tuned my public _config repo and _private config repo in preparation for managing claude code here.
C:\Dev\_Private\README.md drafted
C:\Dev\_Config\README.md drafted but out of date
C:\Dev\_Config\Scripts\_Templates is location for template files though
C:\Dev\_Config\Scripts\ClaudeCode is dedicated for scripts and templates for Claude Code installation and initial setup. This is all public.
Within the ClaudeCode folder there is README.md and claude-config-portability-setup.md
All of the existing powershell scripts were written with claude previously based on the original plan.
We should develop a fresh plan with this new knowledge.
Current repository status:
* C:\Dev\_Config\ = [cshawky/CsDev.LocalAiCodingSetup: Windows 11 setup for AI-assisted coding: Claude Code with the OmniRoute model router, local LLMs (Colibri, llama.cpp, Ollama, LM Studio), Visual Studio 2026 / VS Code, config portable across machines via Git.](https://github.com/cshawky/CsDev.LocalAiCodingSetup)
* C:\Dev\_Private = Similar github private repository
* C:\Dev\_Config repo is currently private until build stabilises and public/private split is correct.
* 
Public repo [cshawky/CsTool.Logger: A compact, fast, basic multi-threaded logger for C# Dotnet Core and Dotnet Framework](https://github.com/cshawky/CsTool.Logger)

Let's get a better plan together for re working the architecture for Claude Code with Omniroute or another model router setup...

### Response

**Don’t point CLAUDE_CONFIG_DIR at the repo itself.*** Setting it moves everything under ~/.claude to that directory, and that includes runtime data. Transcripts and prompt history are stored unencrypted and capture file contents and command output from tools. Login credentials and a plugin cache sit there too. Pointing it at a Git repo risks committing plaintext transcripts of utility SCADA work, even to a private repo. Your 7-Zip-to-OneDrive plan would also sweep that data up. 
claude
claude

Instead, I’d use two locations:

Runtime directory: ```%DEVDRIVE%\Dev\ClaudeHome``` becomes ```CLAUDE_CONFIG_DIR```. It is local only, never in Git, and gets the same drive-letter handling as the rest of your layout.
Authored config: these live in ```_Private``` and are linked into the runtime directory. They are ```CLAUDE.md, settings.json, keybindings.json, rules/, skills/, agents/, output-styles/, themes/ and agent-memory/```.

**Use junctions for folders**, which need no admin rights, and symlinks for the files, which need Developer Mode. **Test early, because some tools replace a symlink with a plain file when they save.** Change a setting via /config, then check that settings.json is still a link. If it isn’t, the fallback is an allowlist .gitignore (* plus !CLAUDE.md and so on) in a repo-resident config dir, or a copy-sync script.

Confirmed  ~/.claude.json does not and should not move under CLAUDE_CONFIG_DIR. Never sync it in either case, since it holds OAuth and trust state.

```txt
_Config\Scripts\ClaudeCode\          (public)
  Install-ClaudeCodeConfig.ps1       idempotent: creates dirs, links, env vars
  templates\                         settings.json, CLAUDE.md, profile.ps1 with placeholders
  README.md
_Private\Claude\                     (private repo)
  user\                              the real CLAUDE.md, settings.json, skills, agents...
  profiles\                          home.ps1, work.ps1, local.ps1 (no secrets)
  omniroute\                         router config, secrets stripped
```

Project-specific conventions belong in each project’s own .claude/, committed to that repo, so work conventions stay in Bitbucket with the work code.

Routing by profile: launch through three small PowerShell functions, claude-home, claude-work and claude-local. Each sets process-scoped variables and then runs claude:

Home: ANTHROPIC_BASE_URL points at OmniRoute, with combos for the free tier and Copilot basic.
Work: points at the Azure Databricks route, with no free-tier providers. Keep these credentials only on machines authorised for them.
Local: points at Colibri or llama.cpp only, as the clean choice for sensitive repos.

Process scope matters because an API key in the environment overrides a Claude subscription login, so a global setting would silently redirect everything. Map Claude Code’s model tiers (the ANTHROPIC_DEFAULT_*_MODEL variables, exact names on the env-vars page) to router combos. Confirm that OmniRoute handles streaming and tool calls properly, because agent quality varies a lot by model. 
claude

Your 0.4 tok/s Colibri test means local models are for batch, background or offline work for now, not the interactive loop. Also check GitHub’s terms before routing a Copilot subscription through a third-party router. Confirm with work IT that Claude Code through the Databricks endpoint is permitted.

Secrets: keep API keys out of settings.json and out of the repo, even a private one. Use Windows Credential Manager or the PowerShell SecretManagement module, or an apiKeyHelper script (check the settings reference).

CLAUDE_CODE_TMPDIR: yes, set it to %DEVDRIVE%\Dev\Temp as a user-level variable. It relocates the scratchpad and pasted-image files. Keep that folder out of Git and out of sync. Also lower cleanupPeriodDays from the 30-day default, since transcripts are plaintext. 
claude

3. Build order
* Create the private repo, rename the public one and archive the old scripts. Patching them for the new design would take longer than rewriting.
* Set CLAUDE_CODE_TMPDIR and CLAUDE_CONFIG_DIR, run claude once, log in and inspect what it created.
* Write the installer to create the links and test the /config write-through.
* Add the claude-home profile and test OmniRoute with the free tier and Copilot combos.
* Clone onto a second machine and run the installer to prove portability.
* Add claude-work when the Databricks key arrives, then claude-local.
* Update both READMEs, then add the FUNDING.yml and topics.

### Microsoft Copilot - Query Sumbolic links
| Type                      | Command                         | Works for | Notes                                                             |
| ------------------------- | ------------------------------- | --------- | ----------------------------------------------------------------- |
| Symbolic Link (File)      | `mklink file.txt target.txt`    | Files     | Most flexible. Can cross volumes and UNC paths.                   |
| Symbolic Link (Directory) | `mklink /D Dir TargetDir`       | Folders   | Best general-purpose folder redirection.                          |
| Junction                  | `mklink /J Dir TargetDir`       | Folders   | Older, very compatible. Local NTFS paths only.                    |
| Hard Link                 | `mklink /H file.txt target.txt` | Files     | Same file, same volume only. Not suitable for folder redirection. |

For application redirection:
* Folder → Folder: use a junction or directory symbolic link
* File → File: use a file symbolic link
* If compatibility with old applications is important, prefer junctions for folders
* If source and destination may be on different drives, use symbolic links
