# OmniRoute Documentation Index

Purpose: fast lookup for "which doc covers X" without re-scanning the whole repo.
Source of truth is always the linked file — this index is a map, not a replacement.
214 files indexed (excludes docs\i18n, docs\changelog). Generated 2026-09-05.
Links are `vscode:///` paths into `C:\Dev\Servers\OmniRoute\repo` — click to open locally.

## Table of Contents

1. [Getting Started](#getting-started)
2. [Guides (user-facing how-to)](#guides)
3. [Architecture](#architecture)
4. [Providers](#providers)
5. [Routing](#routing)
6. [Compression](#compression)
7. [Frameworks & Integrations](#frameworks--integrations)
8. [Security](#security)
9. [Reference](#reference)
10. [Ops / Deployment](#ops--deployment)
11. [Skills (CLI capability docs)](#skills)
12. [Plans](#plans)
13. [Repo meta / contributing / misc](#repo-meta--contributing--misc)

---

## Getting Started

Entry-point docs for a brand-new user. Read these first.

### [AUTO-COMBO-GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/AUTO-COMBO-GUIDE.md)

**Summary:** User guide explaining OmniRoute's `model: "auto"` capability, which automatically evaluates and selects the optimal AI provider for each request based on health, latency, cost, quality, and remaining capacity. Outlines the 6 mode variants (`auto/coding`, `auto/fast`, `auto/cheap`, `auto/smart`, `auto/offline`, `auto/lkgp`), failure recovery layers, and self-healing mechanisms.

**Metadata:**

- tags: getting-started, routing, auto-combo, model-selection, load-balancing, self-healing
- keywords: auto mode, intelligent routing, mode packs, bandit exploration, fallback chain, failure recovery, provider scoring, latency weighting
- answers: "how does model: auto choose which provider to call", "what are the differences between auto/coding and auto/cheap", "how does OmniRoute handle provider failures automatically", "what factors determine provider scores in auto mode"
- related: AUTO-COMBO.md, PROVIDERS-GUIDE.md, FREE-TIERS-GUIDE.md, TROUBLESHOOTING.md
- size: 222 lines

### [FREE-TIERS-GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/FREE-TIERS-GUIDE.md)

**Summary:** Explains how to leverage and combine free AI provider tiers across OmniRoute's catalog, covering recurring quotas, keyless endpoints, signup credits, and promo access without credit cards. Details how to stack multiple free providers for robust fallback capacity (~1.51B tokens/month recurring audited catalog) and explains catalog flags like `hasFree` and `NOAUTH`.

**Metadata:**

- tags: getting-started, free-tier, cost-optimization, providers, quota, onboarding
- keywords: no credit card, free AI access, hasFree, NOAUTH, recurring-uncapped, KYC, signup grant, stacking providers, token pool, discontinued providers
- answers: "is a specific provider free to use", "how do I get free AI access with no credit card", "what happens when my free quota runs out", "how many free tokens can I get per month", "what does NOAUTH mean in the provider catalog"
- related: FREE_TIERS.md, PROVIDERS-GUIDE.md, AUTO-COMBO-GUIDE.md, FREE_PROVIDER_RANKINGS.md
- size: 220 lines

### [PROVIDERS-GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/PROVIDERS-GUIDE.md)
**Summary:** Comprehensive onboarding guide to the four provider authentication types in OmniRoute (Free, API Key, OAuth, and Web Cookie). Walks through connection workflows, comparing free vs. paid tiers, local MLX setups on Apple Silicon, batch-importing credentials from `.env`, and handling connection failures.

**Metadata:**
- tags: getting-started, providers, authentication, credentials, api-keys, oauth, web-cookie
- keywords: provider setup, connect AI service, MLX local models, batch credential import, API key management, provider disconnection, carrier analogy
- answers: "what types of providers does OmniRoute support", "how do I connect an OpenAI or Anthropic API key", "how do I import all my API keys at once from .env", "how does local MLX model setup work"
- related: PROVIDER_REFERENCE.md, WEB-COOKIE-GUIDE.md, QUICK-START.md, FREE-TIERS-GUIDE.md
- size: 335 lines

### [QUICK-START.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/QUICK-START.md)
**Summary:** Fast-track setup guide to install OmniRoute via npm, Docker, or source, launch the server on port 20128, connect a free provider, and verify the endpoint. Demonstrates how to point IDE extensions and CLI tools (VS Code Continue.dev, Codex CLI, Cursor) to OmniRoute's OpenAI-compatible base URL.

**Metadata:**
- tags: getting-started, quickstart, installation, npm, docker, ide-setup
- keywords: 3-minute setup, localhost 20128, Continue.dev configuration, Codex CLI setup, first time run, start server, health check endpoint
- answers: "how do I install and run OmniRoute in under 5 minutes", "what port does OmniRoute run on by default", "how do I configure VS Code Continue to use OmniRoute", "how do I test if OmniRoute is running"
- related: SETUP_GUIDE.md, DOCKER_GUIDE.md, PROVIDERS-GUIDE.md, CLI-INTEGRATIONS.md
- size: 193 lines

### [WEB-COOKIE-GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/getting-started/WEB-COOKIE-GUIDE.md)
**Summary:** Guide to setting up Web Cookie providers that use active browser sessions instead of API keys for web-authenticated AI services. Emphasizes the critical requirement to extract cookies from live Network requests rather than browser storage, and details capabilities, limitations (no tool calling), and validation caveats.

**Metadata:**
- tags: getting-started, providers, web-cookie, authentication, browser-session, claude-web
- keywords: session cookies, DevTools Network tab, cookie storage warning, browser auth, live request headers, Claude Web setup, issue 7857
- answers: "how do Web Cookie providers work in OmniRoute", "why does copying cookies from Application/Storage fail", "where exactly should I copy browser cookies from", "can Web Cookie providers do tool calling"
- related: CLAUDE_WEB.md, CHATGPT_WEB.md, PROVIDERS-GUIDE.md, TROUBLESHOOTING.md
- size: 193 lines

## Guides
User/operator-facing how-tos, generally longer and more detailed than Getting Started.

### [ANTIGRAVITY-ONBOARDING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/ANTIGRAVITY-ONBOARDING.md)
**Summary:** Step-by-step guide for setting up and authenticating Google One AI / Antigravity access within OmniRoute. Explains OAuth authentication, token extraction, quota management, and critical risks associated with credit overage flags.

**Metadata:**
- tags: guides, antigravity, google, onboarding, oauth, setup
- keywords: Google One AI, Antigravity, OAuth setup, cloudcode, daily-cloudcode-pa, token refresh, credit overage, ANTIGRAVITY_CREDITS
- answers: "how do I connect Google Antigravity to OmniRoute", "how do I onboard Google One AI models", "what credentials are needed for Antigravity"
- related: STEALTH_GUIDE.md, PROVIDERS-GUIDE.md, TROUBLESHOOTING.md
- size: 66 lines

### [CLAUDE-CODE-CONFIGURATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/CLAUDE-CODE-CONFIGURATION.md)
**Summary:** Configures the Anthropic Claude Code CLI (`claude-cli`) to route all inference requests through OmniRoute's local endpoint instead of directly to Anthropic. Covers environment variable overrides (`ANTHROPIC_BASE_URL`, `ANTHROPIC_API_KEY`), model aliasing, and session management.

**Metadata:**
- tags: guides, claude-code, cli, configuration, setup, anthropic
- keywords: claude code, claude-cli, ANTHROPIC_BASE_URL, ANTHROPIC_API_KEY, anthropic routing, cli tool config, model mapping
- answers: "how do I use Claude Code with OmniRoute", "how to configure ANTHROPIC_BASE_URL for OmniRoute", "how do I route claude-cli to local models"
- related: CLI-INTEGRATIONS.md, CODEX-CLI-CONFIGURATION.md, STEALTH_GUIDE.md
- size: 102 lines

### [CLI-INTEGRATIONS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/CLI-INTEGRATIONS.md)
**Summary:** Reference guide for integrating various AI developer CLIs with OmniRoute via the unified `omniroute run <target>` launcher wrapper. Covers supported tooling including Claude Code, Codex, Aider, Goose, OpenCode, Qwen-Agent, and Gemini CLI with environment variable overrides.

**Metadata:**
- tags: guides, cli, integrations, tools, wrappers, launcher
- keywords: omniroute run, aider, goose, opencode, qwen, gemini cli, tool wrapper, subshell environment, CLI launcher
- answers: "how do I run Aider with OmniRoute", "how to launch coding CLIs through OmniRoute", "what CLI tools are supported by omniroute run"
- related: CLAUDE-CODE-CONFIGURATION.md, CODEX-CLI-CONFIGURATION.md, SETUP_GUIDE.md
- size: 116 lines

### [CODEX-APP-SERVER-PROVIDER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/CODEX-APP-SERVER-PROVIDER.md)
**Summary:** Technical guide for configuring the `codex-app-server` provider to connect OpenAI Codex through its dedicated app-server protocol. Explains protocol framing, authentication mechanisms, token caching, and error handling for app-server endpoints.

**Metadata:**
- tags: guides, codex, app-server, provider, openai, protocol
- keywords: codex-app-server, app-server protocol, OpenAI Codex, internal transport, streaming protocol, provider config
- answers: "how do I configure the codex-app-server provider", "what is the codex app server protocol in OmniRoute", "how does OmniRoute proxy Codex app-server requests"
- related: CODEX-CLI-CONFIGURATION.md, PROVIDERS-GUIDE.md, STEALTH_GUIDE.md
- size: 206 lines

### [CODEX-CLI-CONFIGURATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/CODEX-CLI-CONFIGURATION.md)
**Summary:** Comprehensive guide for configuring the OpenAI Codex CLI with OmniRoute using TOML configuration files exclusively. Details `~/.codex/config.toml` structure, profile configurations (`~/.codex/<name>.config.toml`), dashboard configuration generator, API key setup, session affinity, and timeout tuning.

**Metadata:**
- tags: guides, codex, cli, configuration, toml, openai
- keywords: codex config.toml, codex-cli, ~/.codex/config.toml, model_context_window, model_auto_compact_token_limit, session affinity, STREAM_IDLE_TIMEOUT_MS
- answers: "how do I configure Codex CLI to use OmniRoute", "why is my codex config.yaml ignored", "how to configure profiles in Codex CLI", "how to fix timeout or context limit errors in Codex CLI"
- related: CODEX-APP-SERVER-PROVIDER.md, CLI-INTEGRATIONS.md, TROUBLESHOOTING.md
- size: 592 lines

### [COST_TRACKING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/COST_TRACKING.md)
**Summary:** Explains OmniRoute's token-based cost and spend tracking architecture, clarifying that dashboard cost represents savings against official commercial API pricing rather than a bill. Details USD rate calculations, real-time pricing sync (`PRICING_SYNC_ENABLED`), spend flush intervals, and CLI inspection commands (`omniroute cost`, `omniroute usage`).

**Metadata:**
- tags: guides, cost, spend, tracking, analytics, pricing, savings
- keywords: cost tracking, spend calculation, token pricing, savings tracker, omniroute cost, omniroute usage, PRICING_SYNC_ENABLED, OMNIROUTE_SPEND_FLUSH_INTERVAL_MS, PATCH /api/pricing
- answers: "how does OmniRoute calculate cost and spend", "how do I sync model pricing data in OmniRoute", "does OmniRoute charge me for API calls", "how to export cost and usage data"
- related: USAGE_QUOTA_GUIDE.md, FREE_PROVIDER_RANKINGS.md, USER_GUIDE.md
- size: 262 lines

### [DOCKER_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/DOCKER_GUIDE.md)
**Summary:** Exhaustive deployment guide for running OmniRoute in Docker and Docker Compose environments. Covers image tagging schemes (`:latest` vs pinned SemVer), SQLite WAL mode persistence with graceful stop timeouts (`--stop-timeout 40`), Caddy auto-TLS HTTPS reverse proxy integration, admission budget controls (`OMNIROUTE_CHAT_MAX_INFLIGHT_BYTES`), and container resource tuning.

**Metadata:**
- tags: guides, docker, deployment, containers, docker-compose, caddy, ops
- keywords: docker-compose, container deployment, SQLite WAL docker, OMNIROUTE_CHAT_MAX_INFLIGHT_BYTES, stop-timeout 40, Caddy reverse proxy, Docker IPv6, healthcheck restart 502
- answers: "how do I deploy OmniRoute using Docker Compose", "how to configure persistent storage for OmniRoute in Docker", "how to set up HTTPS with Caddy for Docker OmniRoute", "why does my Docker container get 502 errors on healthcheck restarts"
- related: SETUP_GUIDE.md, REMOTE-MODE.md, TROUBLESHOOTING.md
- size: 656 lines

### [ELECTRON_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/ELECTRON_GUIDE.md)
**Summary:** Complete manual for developing, packaging, and operating OmniRoute's desktop application built on Electron 41 and electron-builder 26.10. Details how Electron spawns the standalone Next.js server as a managed child process, native `better-sqlite3` Node-API prebuilds, IPC bridge architecture, system tray integrations, and platform-specific installers (Windows `.exe`, macOS `.dmg`, Linux `.AppImage`/`.deb`).

**Metadata:**
- tags: guides, electron, desktop, packaging, gui, cross-platform
- keywords: Electron desktop, electron-builder, standalone child process, system tray, better-sqlite3 prebuilds, OmniRoute.Setup.exe, IPC bridge, prepare:bundle
- answers: "how does the OmniRoute desktop app work", "how do I build and package the Electron app", "how does Electron interact with the Next.js server backend"
- related: PWA_GUIDE.md, SETUP_GUIDE.md, TROUBLESHOOTING.md
- size: 278 lines

### [FEATURES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/FEATURES.md)
**Summary:** Visual feature gallery and architectural highlight of OmniRoute v3.8.x capabilities. Covers Auto Combo with 6 specialized mode packs (coding, fast, cheap, smart, offline, lkgp, chaos), 19 combo routing strategies (including fusion and pipeline), system prompt template parameter substitution, per-session sticky routing, Reasoning Replay cache, and scoped API key administration.

**Metadata:**
- tags: guides, features, overview, dashboard, capabilities, routing
- keywords: feature gallery, Auto Combo modes, fusion strategy, pipeline strategy, prompt templates, sticky sessions, Reasoning Replay, manage scope API keys, GitLab Duo
- answers: "what features are included in OmniRoute v3.8", "what combo routing strategies does OmniRoute support", "how do system prompt templates work in combos"
- related: USER_GUIDE.md, AUTO-COMBO-GUIDE.md, AUTO-COMBO.md
- size: 612 lines

### [FREE_PROVIDER_RANKINGS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/FREE_PROVIDER_RANKINGS.md)
**Summary:** Details the Arena-ELO quality rating system used to rank free and no-auth AI providers across OmniRoute's catalog. Explains how LMArena-style comparative benchmarking feeds the 16-factor Auto-Combo scoring engine via `taskFitness.ts`, with resolution falling back from user overrides to Arena ELO, Models Dev tiers, and static baseline tables.

**Metadata:**
- tags: guides, free-tier, rankings, arena-elo, quality, benchmarks, scoring
- keywords: Arena ELO, provider rankings, taskFitness.ts, quality score, ARENA_ELO_SYNC_ENABLED, free model quality, benchmark tiers
- answers: "how does OmniRoute rank the quality of free providers", "which free AI provider has the best coding performance", "how does Arena ELO impact auto routing"
- related: FREE-TIERS-GUIDE.md, FREE_TIERS.md, AUTO-COMBO.md
- size: 255 lines

### [I18N.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/I18N.md)
**Summary:** Architectural and operational guide for OmniRoute's internationalization system supporting 42 languages and RTL rendering for Arabic and Hebrew. Explains the hash-based incremental translation pipeline powered by OpenAI-compatible LLMs (`npm run i18n:run`), namespace validation (`validate_translation.py`), untranslatable key locks, and locale deprecation policies.

**Metadata:**
- tags: guides, i18n, internationalization, translations, localization, rtl
- keywords: i18n pipeline, translations, 42 languages, RTL support, incremental translation, validate_translation.py, untranslatable-keys.json, locale parity test
- answers: "how do I add or update translations in OmniRoute", "how does the automated LLM translation script work", "how is RTL layout handled for Arabic and Hebrew"
- related: DESIGN_SYSTEM.md, USER_GUIDE.md
- size: 627 lines

### [KIRO_SETUP.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/KIRO_SETUP.md)
**Summary:** Comprehensive guide for integrating AWS-hosted Kiro (CodeWhisperer) accounts into OmniRoute while preventing session invalidation. Explains AWS SSO OIDC client registration constraints (one active session per client), headless credential extraction from `kiro-cli` local SQLite stores, proxy routing, and troubleshooting refresh token errors.

**Metadata:**
- tags: guides, kiro, aws, codewhisperer, setup, authentication, sso
- keywords: Kiro AI, AWS SSO, OIDC client registration, CodeWhisperer, kiro-cli, token validation, refresh token aorAAAAAG, ListAvailableProfiles
- answers: "how do I connect multiple Kiro accounts without session conflicts", "how to import Kiro credentials into OmniRoute", "why does my Kiro token validation fail"
- related: PROVIDERS-GUIDE.md, MANAGEMENT-AUTH.md, TROUBLESHOOTING.md
- size: 201 lines

### [MANAGEMENT-AUTH.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/MANAGEMENT-AUTH.md)
**Summary:** Defines the four distinct credential families authorizing OmniRoute's management endpoints: Dashboard Session JWTs, Machine Tokens (HMAC loopback), Access Tokens (`oma_live_…`), and Scoped API Keys (`manage`/`admin`). Highlights that regular inference keys cannot manage the server, details credential precedence, and provides least-privilege configuration guidelines.

**Metadata:**
- tags: guides, security, auth, management, credentials, api-keys, rbac
- keywords: management auth, credential families, oma_live tokens, machine token, manage scope, admin scope, requireManagementAuth, least privilege
- answers: "how does OmniRoute authenticate management and dashboard requests", "what is the difference between inference keys and management keys", "how to mint an oma_live CLI access token"
- related: ROUTE_GUARD_TIERS.md, ERROR_SANITIZATION.md, USER_GUIDE.md
- size: 160 lines

### [PWA_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/PWA_GUIDE.md)
**Summary:** Guide for installing and using OmniRoute as a Progressive Web App on mobile (iOS Safari, Android Chrome) and desktop environments. Covers web app manifest configuration, service worker caching strategies, offline fallback behavior, navigation request bypass rules, and icon asset requirements.

**Metadata:**
- tags: guides, pwa, mobile, progressive-web-app, offline, service-worker
- keywords: PWA setup, Add to Home Screen, service worker sw.js, offline fallback, webmanifest, iOS safari PWA, standalone display
- answers: "how do I install OmniRoute as a PWA on mobile", "how does offline caching work in OmniRoute PWA", "what are the PWA manifest and service worker files"
- related: ELECTRON_GUIDE.md, SETUP_GUIDE.md
- size: 193 lines

### [REMOTE-MODE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/REMOTE-MODE.md)
**Summary:** Explains how to drive a remote OmniRoute server (on a VPS, home lab, or Tailscale network) using the local `omniroute` CLI on a laptop. Details the `omniroute connect` authentication flow, scoped access token generation, headless port forwarding, network security best practices, and remote API management endpoints.

**Metadata:**
- tags: guides, remote, cli, networking, vps, tailscale, access-tokens
- keywords: remote mode, omniroute connect, remote server CLI, access tokens, oma_live_, tailscale networking, headless auth, port forwarding
- answers: "how do I control a remote OmniRoute instance from my laptop CLI", "how does omniroute connect work", "how to configure access tokens for remote management"
- related: SETUP_GUIDE.md, MANAGEMENT-AUTH.md, DOCKER_GUIDE.md
- size: 471 lines

### [SETUP_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/SETUP_GUIDE.md)
**Summary:** Full installation and setup manual covering all installation methods (npm, pnpm, Docker, Arch AUR, source, and Void Linux XBPS templates). Explains CLI tool configuration, protocol setup for MCP and Agent-to-Agent (A2A), HTTP request timeout tuning, split-port mode, and clean uninstall procedures.

**Metadata:**
- tags: guides, setup, installation, configuration, docker, npm, mcp, a2a
- keywords: setup guide, install methods, npm install, Arch AUR, Void Linux XBPS, split-port mode, MCP protocol, A2A protocol, timeout configuration
- answers: "how do I install and configure OmniRoute from scratch", "how to set up MCP and A2A protocols in OmniRoute", "how do I configure OmniRoute on Arch Linux or Void Linux"
- related: QUICK-START.md, DOCKER_GUIDE.md, UNINSTALL.md
- size: 423 lines

### [TERMUX_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/TERMUX_GUIDE.md)
**Summary:** Guide for deploying OmniRoute as a headless background AI proxy server on Android devices via Termux. Details prerequisite packages, native compilation workarounds for `better-sqlite3`, Next.js Android platform cache directory initialization fixes (`~/.cache`), and LAN accessibility troubleshooting.

**Metadata:**
- tags: guides, termux, android, mobile, headless, setup
- keywords: Termux Android, headless mobile server, better-sqlite3 build, android platform cache fix, ~/.cache nextjs, pkill omniroute, mobile AI proxy
- answers: "how do I run OmniRoute on Android with Termux", "how to fix the Next.js Unsupported platform android error in Termux", "how to compile better-sqlite3 on Termux"
- related: SETUP_GUIDE.md, PWA_GUIDE.md, TROUBLESHOOTING.md
- size: 192 lines

### [THINKING_BUDGET.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/THINKING_BUDGET.md)
**Summary:** Configures thinking and reasoning token parameter rewrites across supported reasoning models. Explains available thinking budget modes (passthrough, custom budget, stripped), runtime singleton hydration (`hydrateThinkingBudgetConfig`), and operator checklists for clients like Codex and Claude Code.

**Metadata:**
- tags: guides, thinking-budget, reasoning, tokens, configuration, ai
- keywords: thinking budget, reasoning tokens, reasoning_content, thinkingBudget, hydrateThinkingBudgetConfig, reasoning parameters, passthrough mode
- answers: "how do I configure thinking token budgets in OmniRoute", "what is thinking budget passthrough mode", "how to adjust reasoning token limits for AI models"
- related: REASONING_REPLAY.md, USER_GUIDE.md, API_REFERENCE.md
- size: 90 lines

### [TIERS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/TIERS.md)
**Summary:** Explains OmniRoute's 3-tier economic routing architecture organizing 352+ supported providers. Details Tier 1 (Subscription / prepaid quotas used first), Tier 2 (Free / no-auth providers for zero-cost fallbacks), and Tier 3 (Pay-as-you-go commercial APIs as last-resort safety nets), including priority combo configuration examples.

**Metadata:**
- tags: guides, tiers, routing, economic-tiers, subscription, free-tier, payg
- keywords: provider tiers, economic routing, Tier 1 subscription, Tier 2 free, Tier 3 pay-as-you-go, priority fallback combo, cost hierarchy
- answers: "how does OmniRoute's 3-tier economic model work", "how to set up subscription-first routing with free fallbacks", "how to optimize AI spend across provider tiers"
- related: FREE-TIERS-GUIDE.md, COST_TRACKING.md, AUTO-COMBO-GUIDE.md
- size: 110 lines

### [TROUBLESHOOTING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/TROUBLESHOOTING.md)
**Summary:** Comprehensive 742-line diagnostic manual covering common operational failures, error codes, and configuration problems across OmniRoute components. Provides step-by-step troubleshooting for auto-mode free pool 429/401 errors, Node.js version mismatches, Docker IPv6 port binds, macOS `better-sqlite3` mach-o rebuilds, proxy issues, and antivirus false positives.

**Metadata:**
- tags: guides, troubleshooting, debugging, errors, diagnostics, fixes
- keywords: troubleshooting guide, quick fixes, 429 rate limit, 401 unauthorized, Docker IPv6, better-sqlite3 rebuild, dlopen mach-o, antivirus false positive, circuit breaker states
- answers: "why am I getting intermittent 429 errors in auto mode", "how do I fix better-sqlite3 native module errors on macOS", "why does Docker connection reset on port 20128", "what should I do if login crashes with a blank page"
- related: SETUP_GUIDE.md, DOCKER_GUIDE.md, RESILIENCE_GUIDE.md
- size: 742 lines

### [UNINSTALL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/UNINSTALL.md)
**Summary:** Guide for cleanly uninstalling OmniRoute across all supported deployment methods. Covers standard removal preserving database and configuration in `~/.omniroute` (`npm run uninstall`), full purge deleting all keys and databases (`npm run uninstall:full`), manual directory cleanup, and running process verification.

**Metadata:**
- tags: guides, uninstall, cleanup, purge, removal, maintenance
- keywords: uninstall guide, uninstall:full, purge configuration, ~/.omniroute removal, stop omniroute process, npm uninstall -g, clean uninstall
- answers: "how do I completely remove OmniRoute from my computer", "how to uninstall OmniRoute while keeping my database and settings", "how to wipe all OmniRoute data and config files"
- related: SETUP_GUIDE.md, TROUBLESHOOTING.md
- size: 162 lines

### [USAGE_QUOTA_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/USAGE_QUOTA_GUIDE.md)
**Summary:** Detailed user and operator guide for tracking request volume, token usage, error analytics, and enforcing per-API-key quota limits. Explains the underlying usage tracking architecture (`usage.ts`, `quotaSnapshots.ts`), quota window enforcement (rolling, monthly), historical snapshot aggregation, and usage diagnostic steps.

**Metadata:**
- tags: guides, usage, quota, spend, tracking, analytics, rate-limiting
- keywords: usage tracking, quota limits, quotaLimit, quotaWindow, quotaSnapshots, error analytics, token tracking, usageAnalytics.ts
- answers: "how do I set up per-key quota limits in OmniRoute", "why is my API key quota not enforcing", "how does OmniRoute track token usage and request history"
- related: COST_TRACKING.md, DATABASE_GUIDE.md, USER_GUIDE.md
- size: 434 lines

### [USER_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/USER_GUIDE.md)
**Summary:** The central 1313-line comprehensive user manual for OmniRoute covering dashboard navigation, provider connections, combo configuration, CLI tool setup, settings management, and operational workflows. Includes practical case studies for zero-cost developer setups, always-on resilient high-availability pipelines, and team deployments.

**Metadata:**
- tags: guides, user-guide, dashboard, combos, providers, settings, manual
- keywords: comprehensive user guide, dashboard walkthrough, provider setup, combo creation, zero-cost setup, high availability combo, settings tabs
- answers: "how do I configure and use OmniRoute dashboard features", "how to create a zero-cost AI setup with free fallbacks", "how to configure combos and models in OmniRoute"
- related: SETUP_GUIDE.md, FEATURES.md, AUTO-COMBO-GUIDE.md
- size: 1313 lines

### [VSCODE-COPILOT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/guides/VSCODE-COPILOT.md)
**Summary:** Guide for installing and configuring the `OmniCopilot` VS Code extension to expose all OmniRoute-served models directly inside the native GitHub Copilot Chat model picker. Explains installation across VS Code and open-source editor forks (Cursor, Windsurf, VSCodium), extension settings, embedded dashboard panels, and model list refresh workflows.

**Metadata:**
- tags: guides, vscode, copilot, extension, omnicopilot, ide-integration
- keywords: OmniCopilot, VS Code extension, GitHub Copilot Chat, model picker, Cursor copilot, Windsurf, DASHBOARD_ALLOW_EMBED, ?prefix=alias
- answers: "how do I use OmniRoute models inside VS Code Copilot Chat", "how to install and configure the OmniCopilot extension", "why are my OmniRoute models not showing in VS Code Copilot"
- related: CLI-INTEGRATIONS.md, CLAUDE-CODE-CONFIGURATION.md, REMOTE-MODE.md
- size: 153 lines

## Architecture
Internal design docs — read these for "how does X work under the hood" / contributing to core.

### [ADAPTIVE_ROUTING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/ADAPTIVE_ROUTING.md)
**Summary:** Documents OmniRoute's adaptive routing feedback loop that captures typed routing-outcome events on the `RoutingEventBus` and computes an Exponentially Weighted Moving Average (EWMA) quality signal to dynamically adjust auto-combo scores. Explains the OpenTelemetry metrics export, stream timing instrumentation, and the explainability endpoint (`GET /api/v1/routing/explain`) operating alongside the circuit breaker stack.

**Metadata:**
- tags: architecture, routing, adaptive-routing, quality-feedback, ewma, telemetry, explainability
- keywords: EWMA, RoutingEventBus, routing quality, outcome scoring, OpenTelemetry, stream timing, telemetry, explainability endpoint, /api/v1/routing/explain, failure classification, latency tracking
- answers: "how does adaptive routing score provider quality", "how do I inspect why a specific provider was selected", "how does OmniRoute export routing metrics to OpenTelemetry", "how does the EWMA quality decay work"
- related: AUTO-COMBO.md, RESILIENCE_GUIDE.md, ROUTER_BACKENDS.md
- size: 351 lines

### [admission-lanes.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/admission-lanes.md)
**Summary:** Explains OmniRoute's two distinct admission-lane systems: (1) byte-level process-wide chat body admission (`chatBodyAdmission.ts`) that guards against heap amplification from large coding-agent payloads using a single shared process budget, and (2) adaptive per-tenant concurrency lanes. Details the `413 body_exceeds_budget` rejection semantics, the `tryAcquireHealthyHeadroom` burst escape hatch for large multi-turn responses, and multi-process deployment constraints.

**Metadata:**
- tags: architecture, admission-control, memory, heap-protection, concurrency, scale-out, issue-9654
- keywords: chatBodyAdmission, heap amplification, body budget, body_exceeds_budget, 413 payload too large, tryAcquireHealthyHeadroom, token budget, process-wide admission, concurrency lanes, OOM guard
- answers: "why am I getting 413 body_exceeds_budget errors", "how does OmniRoute protect against out-of-memory crashes from large prompt bodies", "how do admission lanes work in multi-process deployments", "how does the headroom burst allocation work"
- related: ARCHITECTURE.md, RESILIENCE_GUIDE.md, CODEBASE_DOCUMENTATION.md
- size: 142 lines

### [ARCHITECTURE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/ARCHITECTURE.md)
**Summary:** Top-level architectural overview of OmniRoute (v3.8.40) as a local AI routing gateway and dashboard. Details the unified Next.js 16 App Router architecture, the 355+ provider catalog with 108 native executors, multi-modal support (text, audio, vision, video, embeddings), the open-sse streaming engine, embedded MCP/A2A servers, TLS stealth fingerprinting, and prompt compression (Caveman/RTK).

**Metadata:**
- tags: architecture, system-design, open-sse, streaming, routing, mcp, a2a, tls-client, multi-modal
- keywords: Next.js 16 App Router, open-sse workspace, 355 providers, 108 executors, MCP server, A2A server, Caveman compression, RTK, WebSocket bridge, SQLite WAL, Better-SQLite3, full system design
- answers: "how is OmniRoute structured overall", "what is the open-sse workspace and how does it handle streaming", "what protocols does OmniRoute support besides OpenAI chat completions", "how do MCP and A2A servers integrate into OmniRoute"
- related: CODEBASE_DOCUMENTATION.md, REPOSITORY_MAP.md, AUTHZ_GUIDE.md, RESILIENCE_GUIDE.md, ROUTER_BACKENDS.md
- size: 1160 lines

### [AUTHZ_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/AUTHZ_GUIDE.md)
**Summary:** Defines OmniRoute's route-aware authorization pipeline that classifies incoming HTTP requests into three deterministic route classes (`PUBLIC`, `CLIENT_API`, `MANAGEMENT`) evaluated against API Key Bearer tokens or Dashboard Session JWTs. Details the fail-closed evaluation pipeline, the `isRequireApiKeyEnabled()` feature flag hierarchy, and standard security headers (`x-omniroute-route-class`, `x-omniroute-auth-kind`).

**Metadata:**
- tags: architecture, security, authz, authorization, route-guard, jwt, api-keys, rbac
- keywords: route-aware auth, PUBLIC vs CLIENT_API vs MANAGEMENT, requireManagementAuth, assertAuth, x-omniroute-route-class, isRequireApiKeyEnabled, dashboard session JWT, loopback auth
- answers: "how does OmniRoute authenticate API requests vs dashboard requests", "what are the three route authorization classes", "how do I secure the management API endpoints", "how does the route classifier prevent unauthorized access"
- related: ROUTE_GUARD_TIERS.md, MANAGEMENT-AUTH.md, CODEBASE_DOCUMENTATION.md
- size: 270 lines

### [cluster-decisions.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/cluster-decisions.md)
**Summary:** Architecture Decision Record (ADR) detailing the optional clustering sidecar strategy. Introduces two opt-in docker-compose profiles (`memory` with Qdrant v1.12.4 for >1M embedding scale and `bifrost` with MaximHQ Bifrost v1.6.11 for high-throughput Go-based routing) while preserving single-container SQLite as the zero-config default, with explicit rationale for rejecting PostgreSQL, Redis/Dragonfly, NATS, and Envoy.

**Metadata:**
- tags: architecture, adr, clustering, docker-compose, qdrant, bifrost, sidecar, scalability
- keywords: ADR, cluster sidecars, Qdrant vector store, MaximHQ Bifrost, docker-compose profiles, horizontal scaling, zero-config default, rejected architectures, PostgreSQL alternative
- answers: "how can OmniRoute scale to support millions of embeddings", "what is the Bifrost sidecar and when should I use it", "why does OmniRoute use SQLite instead of PostgreSQL by default", "how do I enable the memory and bifrost docker profiles"
- related: ROUTER_BACKENDS.md, persistence-backend-boundary.md, DOCKER_GUIDE.md
- size: 102 lines

### [CODEBASE_DOCUMENTATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/CODEBASE_DOCUMENTATION.md)
**Summary:** Exhaustive developer walkthrough of the OmniRoute codebase (v3.8.51) detailing the tech stack (Next.js 16, TypeScript 6.0, Node 22/24, Better-SQLite3, Electron 41), repository layout, runtime layering (`src/app/`, `src/lib/`, `src/domain/`, `src/server/`, `src/shared/`, `open-sse/`), and step-by-step contribution guides for adding providers, API routes, DB modules, MCP tools, and A2A skills.

**Metadata:**
- tags: architecture, codebase, contributing, developer-guide, tech-stack, conventions, nextjs16
- keywords: codebase walkthrough, directory guide, Next.js App Router layout, src/lib structure, open-sse workspace layout, how to add provider, how to add MCP tool, conventions and rules, developer onboarding
- answers: "where is the core routing logic implemented in the repository", "how do I add a new AI provider to OmniRoute", "what conventions must be followed when adding database modules", "how is the open-sse streaming package structured"
- related: REPOSITORY_MAP.md, ARCHITECTURE.md, QUALITY_GATES.md
- size: 856 lines

### [DESIGN_SYSTEM.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/DESIGN_SYSTEM.md)
**Summary:** Documents OmniRoute's UI visual identity and design system tokens shared across the Next.js dashboard (`src/app/globals.css`) and public marketing site. Details the 32px graph-paper background grid, CSS token variables for dark/light themes, status colors (success `#22c55e`, warning `#f59e0b`, error `#ef4444`), component primitive standards (Checkbox, Textarea), and the migration from custom helpers to `twMerge(clsx(...))`.

**Metadata:**
- tags: architecture, ui, design-system, tailwind, css-tokens, components, theme
- keywords: graph paper grid, 32px grid, CSS tokens, global.css, twMerge clsx, UI primitives, accent violet focus ring, theme tokens, dark mode palette, dashboard styling
- answers: "how are design tokens and colors standardized across OmniRoute", "how do I use the graph paper background grid in UI components", "what are the color token standards for status badges", "how should Tailwind utility classes be merged in components"
- related: MONITORING_SECTIONS.md, FEATURES.md
- size: 233 lines

### [MONITORING_SECTIONS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/MONITORING_SECTIONS.md)
**Summary:** Outlines the sidebar navigation and dashboard page hierarchy reorganization (v3.8.40) that introduced a dedicated "Costs" section alongside "Monitoring & Logs". Specifies i18n translation namespaces (`sidebar.costsSection`, `activity.*`), legacy ID backward compatibility mappings (`logs-activity` in `HIDEABLE_SIDEBAR_ITEM_IDS`), and the split between system health and financial spend analytics.

**Metadata:**
- tags: architecture, dashboard, navigation, monitoring, costs, sidebar, i18n
- keywords: sidebar navigation, Costs section, monitoring pages, HIDEABLE_SIDEBAR_ITEM_IDS, activity logs, spend dashboard, i18n namespaces, sidebar visibility
- answers: "how is the dashboard sidebar navigation structured", "where did the cost and spend tracking pages move in the UI", "how do I add or hide sidebar menu items", "what i18n namespaces control sidebar labels"
- related: DESIGN_SYSTEM.md, COST_TRACKING.md, USAGE_QUOTA_GUIDE.md
- size: 147 lines

### [persistence-backend-boundary.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/persistence-backend-boundary.md)
**Summary:** Architecture Decision Record (ADR #8075) proposing a pluggable asynchronous repository pattern boundary for OmniRoute persistence without altering the existing synchronous SQLite singleton. Evaluates multi-tenant isolation, SQLite-specific extensions (`FTS5`, `sqlite-vec`), and migration portability while explicitly defining non-goals such as not adding external DB dependencies or forcing immediate PostgreSQL support.

**Metadata:**
- tags: architecture, adr, persistence, database, sqlite, repository-pattern, issue-8075
- keywords: persistence boundary, repository pattern, async DB interface, SQLite singleton, SqliteAdapter, driverFactory, better-sqlite3, multi-tenancy, database abstraction
- answers: "is OmniRoute planning to support databases other than SQLite", "what is the proposed repository abstraction layer in issue 8075", "how does OmniRoute handle SQLite-specific features like FTS5 and sqlite-vec", "how will database access be decoupled from better-sqlite3"
- related: cluster-decisions.md, ARCHITECTURE.md, CODEBASE_DOCUMENTATION.md
- size: 233 lines

### [QUALITY_GATES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/QUALITY_GATES.md)
**Summary:** Authoritative reference for all ~90 CI quality gate scripts and ratchet engines in OmniRoute. Details PR validation tiers across fast-path release workflows (`quality.yml`), blocking checks (`lint`, `quality-gate`, `quality-extended`, `docs-sync-strict`), the `quality-baseline.json` ratchet engine that prevents test/coverage backsliding, forgotten sibling test detection, and allowlist governance rules.

**Metadata:**
- tags: architecture, quality-gates, ci, testing, linting, ratchet, github-actions
- keywords: quality gates, ratchet engine, quality-baseline.json, forgotten sibling tests, CI checks, check scripts, coverage ratchet, test masking gate, allowlist policy, PR fast-path
- answers: "why did my PR fail a quality gate check in CI", "how does the quality baseline ratchet work", "what is the forgotten sibling tests check", "how do I add an exception to the quality allowlist"
- related: REPOSITORY_MAP.md, CODEBASE_DOCUMENTATION.md
- size: 499 lines

### [REPOSITORY_MAP.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/REPOSITORY_MAP.md)
**Summary:** Fast-lookup directory map and file index of the entire OmniRoute repository (v3.8.40). Provides concise one-line descriptions and links for every top-level folder (`src/`, `open-sse/`, `electron/`, `bin/`, `scripts/`, `docs/`, `skills/`, `config/`), root configuration file, and submodule, serving as the starting point for engineers navigating the project structure.

**Metadata:**
- tags: architecture, repository-map, navigation, project-structure, directory-tree, file-index
- keywords: codebase map, directory structure, folder index, root files, open-sse layout, src layout, scripts catalog, navigation guide, file locator
- answers: "where are specific files or modules located in the repository", "what is the purpose of each top-level folder in OmniRoute", "what do all the root configuration files do", "where do tests, skills, and documentation live"
- related: CODEBASE_DOCUMENTATION.md, ARCHITECTURE.md
- size: 585 lines

### [RESILIENCE_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/RESILIENCE_GUIDE.md)
**Summary:** Comprehensive operational guide to OmniRoute's three-tier resilience architecture: (1) Provider Circuit Breaker (CLOSED/DEGRADED/OPEN/HALF_OPEN for entire upstreams on 5xx/408 errors), (2) Connection Cooldown (exponential backoff per API key/account on 429/auth errors), and (3) opt-in global Provider Cooldown window gate. Also covers session affinity pinning, model lockout cooldowns, rate-limit queues, and upstream error status restatement.

**Metadata:**
- tags: architecture, resilience, circuit-breaker, failover, cooldown, session-affinity, error-handling
- keywords: circuit breaker, connection cooldown, provider cooldown, 3-layer resilience, session affinity pin, model lockout, exponential backoff, rate limit queue, upstream status restatement, anti-thundering-herd
- answers: "how does OmniRoute handle failing AI provider connections", "what is the difference between provider circuit breaker and connection cooldown", "how does session affinity pin multi-turn agent chats to one account", "how do model lockout and retry gates work on 429 errors"
- related: AUTO-COMBO.md, ADAPTIVE_ROUTING.md, TROUBLESHOOTING.md
- size: 656 lines

### [ROUTER_BACKENDS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/architecture/ROUTER_BACKENDS.md)
**Summary:** Architecture Decision Record (v3.8.43) defining the dual-axis contract for routing engines and embedded services: Lifecycle (`embedded` vs `external`) and Role (`routing` vs `service`). Explains the typed `RouterBackendDefinition` registry, integration with third-party engines (`ts` native, `bifrost`, `cliproxy`, `9router`), failover modes (`forced` vs `auto`), and dashboard status polling via `useServiceStatus.ts`.

**Metadata:**
- tags: architecture, adr, router-backends, embedded-services, bifrost, cliproxy, 9router, lifecycle
- keywords: router backends, embedded services, RouterBackendDefinition, RouterBackendLifecycle, Bifrost proxy, CLIProxy, 9Router, service status polling, forced vs auto fallback
- answers: "how does OmniRoute integrate external routing engines like Bifrost or 9Router", "what is the difference between embedded and external service lifecycles", "how do fallback modes work when an alternative router fails", "where is the router backend registry defined"
- related: cluster-decisions.md, ARCHITECTURE.md, CODEBASE_DOCUMENTATION.md
- size: 150 lines

## Providers
Per-provider integration details.

### [AGENTROUTER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/AGENTROUTER.md)
**Summary:** Setup and troubleshooting guide for AgentRouter (`agentrouter`), an Anthropic-compatible relay requiring strict Claude Code wire-image matching (User-Agent, headers, beta flags). Explains how OmniRoute's native provider bakes in the exact wire image, and details common errors like `unauthorized client detected`, WAF challenge blocks, and duplicate provider routing collisions.

**Metadata:**
- tags: providers, agentrouter, anthropic-compatible, claude-code, relay, wire-image
- keywords: agentrouter.org, wire image, unauthorized client detected, Claude Code emulation, stainless headers, new_api_error, WAF block, duplicate provider conflict
- answers: "how do I configure AgentRouter in OmniRoute", "why does AgentRouter return unauthorized client detected", "how do I fix HTML WAF errors when using AgentRouter", "what wire image headers does AgentRouter require"
- related: CLAUDE_WEB.md, FREE_TIERS.md, PROVIDERS-GUIDE.md
- size: 198 lines

### [ALIBABA-QWEN-PROVIDER-FAMILIES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/ALIBABA-QWEN-PROVIDER-FAMILIES.md)
**Summary:** Documents the architecture decision (Issue #7854) representing Alibaba Cloud Model Studio and Qwen Cloud products as four distinct provider families (`alibaba`, `bailian-coding-plan`, `qwen-cloud`, `qwen-cloud-token-plan`). Treats regional endpoints (Beijing vs. Singapore) as connection data rather than separate products, maintains `alibaba-cn` as a compatibility alias, and defines model discovery intersection rules.

**Metadata:**
- tags: providers, alibaba, qwen, bailian, coding-plan, token-plan, regional-endpoints, issue-7854
- keywords: Model Studio, DashScope, Bailian coding plan, Qwen Cloud, Singapore region, Beijing region, alibaba-cn alias, live-intersection discovery, Qwen 2.5
- answers: "how are Alibaba and Qwen providers differentiated in OmniRoute", "how do I connect to Alibaba Cloud Beijing vs Singapore endpoints", "how does the Bailian Coding Plan provider work", "why is alibaba-cn deprecated in favor of alibaba"
- related: PROVIDER_REFERENCE.md, PROVIDERS-GUIDE.md, MODEL_EXPOSURE_LIST.md
- size: 137 lines

### [CHATGPT_WEB.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/CHATGPT_WEB.md)
**Summary:** Technical documentation for the `chatgpt-web-codex` (alias `cgpt-codex`) provider, which bridges Codex Responses turns through authenticated ChatGPT browser sessions. Details the formal retirement and migration of legacy `chatgpt-web`/`cgpt-web` providers (HTTP 410 `PROVIDER_RETIRED`), WebSocket bridging with HTTP/SSE fallback, and turn-pinning mechanics.

**Metadata:**
- tags: providers, chatgpt-web, codex, responses-api, browser-auth, retirement, migration-168
- keywords: chatgpt-web-codex, cgpt-codex, PROVIDER_RETIRED, proof-of-work provenance, Responses bridge, turn pinning, session leases, HTTP 410
- answers: "how do I use ChatGPT web sessions with Codex in OmniRoute", "why did the old chatgpt-web provider return HTTP 410", "how does turn pinning work in chatgpt-web-codex", "what migration runs to retire legacy ChatGPT web connections"
- related: WEB-COOKIE-GUIDE.md, CODEX-APP-SERVER-PROVIDER.md, CLAUDE_WEB.md
- size: 151 lines

### [CLAUDE_WEB.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/CLAUDE_WEB.md)
**Summary:** Reference implementation guide for the `claude-web` cookie provider, which translates OpenAI-format chat requests into authenticated `claude.ai` browser sessions. Details organization discovery, TLS client transport with fallback to pooled Playwright browser contexts, strict SSE stream translation, and deterministic test suites.

**Metadata:**
- tags: providers, claude-web, web-cookie, browser-session, playwright, tls-transport, sse
- keywords: claude.ai session, organization resolution, browserPool, claudeTlsClient, anti-bot challenge, session auto-refresh, cookie parsing
- answers: "how does OmniRoute authenticate against claude.ai without an API key", "how does claude-web handle Cloudflare challenges and auto-refresh", "which Claude models are exposed via claude-web", "how does the Playwright browser transport fallback work"
- related: WEB-COOKIE-GUIDE.md, PROVIDERS-GUIDE.md, CHATGPT_WEB.md
- size: 186 lines

### [CURSOR_IMAGE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/CURSOR_IMAGE.md)
**Summary:** Documentation for Cursor plan image generation exposed on `POST /v1/images/generations` (`cursor/auto`, `cursor/composer-2`, `cursor/composer-2.5`) via the `cursor-agent-image` format. Explains the process-spawning design using the `agent` CLI against the user's seat, the strict peer-locality gate (restricting execution to loopback and LAN callers), and concurrency limits.

**Metadata:**
- tags: providers, cursor, image-generation, agent-cli, peer-locality, security
- keywords: cursor image, cursor/auto, composer-2, agent binary, AUTHZ_HEADER_PEER_LOCALITY, CURSOR_IMG_MAX_CONCURRENT, process spawn, b64_json
- answers: "how does Cursor image generation work in OmniRoute", "why is Cursor image generation restricted to loopback and LAN", "how do I configure the cursor-agent binary path", "what concurrency limits apply to Cursor image generation"
- related: CURSOR-API-KEY-AND-CLI.md, CURSOR-DOCKER.md, MANAGEMENT-AUTH.md
- size: 76 lines

### [CURSOR-API-KEY-AND-CLI.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/CURSOR-API-KEY-AND-CLI.md)
**Summary:** Guide to using Cursor with OmniRoute without an active IDE session via the `cursor-api` provider (`crsr_...` key) and the Cursor CLI passthrough (`agent`). Explains how OmniRoute exchanges user API keys for session tokens against `api2.cursor.sh`, intercepts CLI RPCs, logs usage, and manages key revocations and token lifetimes.

**Metadata:**
- tags: providers, cursor, cursor-api, cursor-cli, agent-passthrough, token-exchange
- keywords: crsr_ API key, cursor-cli passthrough, CURSOR_API_ENDPOINT, token exchange, session JWT, api2.cursor.sh, RPC forwarding, cua alias
- answers: "how do I use a Cursor API key (crsr_...) in OmniRoute", "how do I route Cursor CLI traffic through OmniRoute for logging", "how does OmniRoute exchange Cursor API keys for session tokens", "what errors occur when Cursor credentials fail"
- related: CURSOR_IMAGE.md, CURSOR-DOCKER.md, CLI-INTEGRATIONS.md
- size: 124 lines

### [CURSOR-DOCKER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/CURSOR-DOCKER.md)
**Summary:** Explains how to operate the Cursor provider when OmniRoute is deployed inside Docker, where filesystem and IPC isolation break local IDE database auto-import. Recommends the browser-based PKCE login flow and provides fallback instructions for extracting access and refresh tokens from host SQLite databases (`state.vscdb`).

**Metadata:**
- tags: providers, cursor, docker, pkce, oauth, token-import, sqlite
- keywords: state.vscdb, Cursor Docker setup, PKCE browser login, token import, cursorAuth/accessToken, cursorAuth/refreshToken, machineId, container isolation
- answers: "why does Cursor IDE auto-import fail inside Docker", "how do I log into Cursor when running OmniRoute in Docker", "how do I extract Cursor tokens from state.vscdb on macOS or Linux", "how do refresh tokens work with manual Cursor imports"
- related: ZED-DOCKER.md, DOCKER_GUIDE.md, CURSOR-API-KEY-AND-CLI.md
- size: 130 lines

### [ZED-DOCKER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/providers/ZED-DOCKER.md)
**Summary:** Explains why standard OS keychain credential imports fail for Zed IDE when OmniRoute runs in Docker due to IPC and filesystem isolation. Provides step-by-step instructions for using the Manual Token Import tab, extracting keys from host keychains (`secret-tool`, Keychain Access), and invoking the manual import REST API.

**Metadata:**
- tags: providers, zed, docker, keychain, secret-tool, credential-manager, manual-import
- keywords: Zed IDE, libsecret, keytar, manual token import, zedDockerEnvironment, host keychain extraction, language_models settings
- answers: "how do I import Zed API keys into OmniRoute inside Docker", "why does Zed keychain import return HTTP 422 in Docker", "where does Zed store API keys on Linux and macOS hosts", "how do I call the Zed manual import API directly"
- related: CURSOR-DOCKER.md, DOCKER_GUIDE.md, PROVIDERS-GUIDE.md
- size: 129 lines

## Routing

### [AUTO-COMBO.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/AUTO-COMBO.md)
**Summary:** Technical deep dive into the Auto-Combo engine powering zero-config `auto/` routing, 19 routing strategies (e.g. LKGP, Fusion, Latency, Cost), and 6 mode packs. Details the 16-factor scoring formula, task fitness lookups, OpenRouter-style category×tier suffix composition (`auto/coding:fast`), live Arena-ELO integration, and per-API-key candidate exclusions (#7819).

**Metadata:**
- tags: routing, auto-combo, scoring-algorithm, mode-packs, strategies, task-fitness, fusion
- keywords: 16-factor scoring, suffix composition, virtual combo, bandit exploration, LKGP, self-healing, arena-elo, candidate overrides, auto/chaos, fusion fallback
- answers: "how does the 16-factor scoring formula rank models in auto mode", "how do I use category and tier suffixes like auto/coding:fast", "how does session stickiness work with LKGP in Auto-Combo", "what routing strategies are available in OmniRoute", "how do I exclude specific candidates from an auto-combo channel per API key"
- related: AUTO-COMBO-GUIDE.md, MODEL_EXPOSURE_LIST.md, STRICT_ZERO_COST.md, SUBSCRIPTION_LADDER.md, REASONING_ROUTING.md
- size: 778 lines

### [MODEL_EXPOSURE_LIST.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/MODEL_EXPOSURE_LIST.md)
**Summary:** Documents the opt-in `modelVisibilityAllowlist` and `modelVisibilityDenylist` settings (Issue #11481) for curating which models appear in the `/v1/models` catalog and `auto/*` candidate pools. Explains how the two settings enforce matching rules via glob patterns (`*`/`?`) across both catalog advertisement and auto-combo pool creation chokepoints without blocking explicit model dispatches.

**Metadata:**
- tags: routing, models, catalog, visibility, allowlist, denylist, filtering
- keywords: modelVisibilityAllowlist, modelVisibilityDenylist, glob matching, candidate pool filtering, model curation, chokepoints, Issue 11481, hidePaidModels
- answers: "how do I restrict which models are visible in the /v1/models API", "how do I hide specific models from auto-routing pools using globs", "what is the precedence between modelVisibilityDenylist and modelVisibilityAllowlist", "why are explicit model calls still permitted when excluded from exposure lists"
- related: AUTO-COMBO.md, STRICT_ZERO_COST.md, PROVIDER_REFERENCE.md
- size: 67 lines

### [QUOTA_SHARE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/QUOTA_SHARE.md)
**Summary:** Technical specification of the Quota Sharing Engine that distributes provider rate limits (e.g. 5-hour or hourly windows) fairly across multiple API keys using Deficit Round Robin (DRR) scheduling. Covers SQLite/Redis counter stores, 2-bucket sliding window tracking, saturation gating, combo soft penalties, and dashboard management views.

**Metadata:**
- tags: routing, quota-sharing, rate-limiting, fair-share, deficit-round-robin, multi-tenant
- keywords: DRR scheduler, quota pools, sliding window counter, saturation threshold, soft deprioritize penalty, fail-open, Redis quota store, plan resolver, burn rate
- answers: "how does OmniRoute prevent one API key from consuming all upstream quota", "how does the Deficit Round Robin algorithm balance quota sharing", "how do I configure Redis for distributed quota sharing across OmniRoute instances", "what happens when a provider quota pool reaches saturation"
- related: USAGE_QUOTA_GUIDE.md, COST_TRACKING.md, AUTO-COMBO.md
- size: 359 lines

### [REASONING_REPLAY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/REASONING_REPLAY.md)
**Summary:** Documents the Reasoning Replay Cache (Issue #1628), which captures thinking-mode `reasoning_content` and transparently injects it into follow-up turns for strict upstream providers. Explains the hybrid in-memory/SQLite persistence, write gating via `requiresReasoningReplay`, expiration cleanup, and formatting behavior for non-strict providers.

**Metadata:**
- tags: routing, reasoning, thinking-models, cache, replay, sqlite, multi-turn
- keywords: reasoning_content, thinking mode, Param Incorrect error, hybrid cache, tool_call_id index, requiresReasoningReplay, cache cleanup, SQLite migration 033
- answers: "why do thinking models return HTTP 400 Param Incorrect on multi-turn chats", "how does OmniRoute cache and restore reasoning_content across requests", "how does the reasoning replay cache survive server restarts", "how does OmniRoute strip reasoning content for OpenAI-compatible providers"
- related: REASONING_ROUTING.md, THINKING_BUDGET.md, RESILIENCE_GUIDE.md, TROUBLESHOOTING.md
- size: 172 lines

### [REASONING_ROUTING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/REASONING_ROUTING.md)
**Summary:** Explains reasoning routing rules configured under Settings → Global Routing to dynamically rewrite models, reasoning effort levels, and thinking token budgets based on incoming request metadata. Details scope precedence (`apiKey` → `combo` → `model` → `global`), effort inheritance modes (`inherit`, `default`, `force`), and compatibility validation across chat, responses, and WebSocket transports.

**Metadata:**
- tags: routing, reasoning, thinking-budget, rules, effort-mode, global-routing
- keywords: reasoning routing rules, sourceEffort, effortMode, targetEffort, budgetAction, requestTags, rule simulator, migration 126
- answers: "how do I configure global rules to enforce reasoning effort across models", "how does OmniRoute evaluate reasoning rule priority and scope", "how do I simulate reasoning routing rules without making upstream calls", "how do reasoning rules interact with thinking token budgets"
- related: THINKING_BUDGET.md, REASONING_REPLAY.md, AUTO-COMBO.md
- size: 79 lines

### [STRICT_ZERO_COST.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/STRICT_ZERO_COST.md)
**Summary:** Documents the `freeAccessPolicy: "strict"` and `excludeTosAvoid` settings that provide hard guarantees against accidental financial spend in `auto/*` routing. Explains how it evaluates live quota headroom, verifies `hardStopGuaranteed` flags, excludes stale or uncurated connections, rewrites candidate connection allowlists, and enforces fail-closed isolation.

**Metadata:**
- tags: routing, zero-cost, free-tier, guardrails, spend-protection, fail-closed
- keywords: strict zero cost, freeAccessPolicy, hardStopGuaranteed, excludeTosAvoid, connection allowlist rewrite, dry-run script, fail-closed, accidental billing
- answers: "how do I ensure OmniRoute never routes to a paid model or overage-billed account", "what is the difference between hidePaidModels and freeAccessPolicy strict", "how does strict zero cost handle unverified quota readings", "how do I test strict zero cost using the dry-run CLI script"
- related: FREE-TIERS-GUIDE.md, FREE_TIERS.md, SUBSCRIPTION_LADDER.md, AUTO-COMBO.md
- size: 168 lines

### [SUBSCRIPTION_LADDER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/routing/SUBSCRIPTION_LADDER.md)
**Summary:** Technical specification for subscription-first auto-routing IDs (`auto/subscription` and `auto/thrifty`), which prioritize plan-included seats before escalating through a 5-rung cost ladder. Details connection billing classification (`subscription`, `metered`, `keyless`), fail-closed vs. fail-open behaviors, anti-flap hysteresis bands, and quota reset cache recovery.

**Metadata:**
- tags: routing, subscription, cost-ladder, thrifty, plan-included, failover
- keywords: auto/subscription, auto/thrifty, 5-rung ladder, ConnectionBillingClass, hard-stop overage, hysteresis band, anti-flap, reentryMinRemainingPercent, clampCooldownToReset
- answers: "how do I prioritize my paid subscription seats before using pay-as-you-go keys", "what is the difference between auto/subscription and auto/thrifty", "how does OmniRoute prevent thrashing between free and paid rungs near quota limits", "how does the subscription ladder detect when provider quotas reset"
- related: STRICT_ZERO_COST.md, AUTO-COMBO.md, FREE-TIERS-GUIDE.md, COST_TRACKING.md
- size: 183 lines

## Compression
Prompt/context compression pipeline.

### [COMPRESSION_ENGINES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/COMPRESSION_ENGINES.md)
**Summary:** Engine registry for OmniRoute's modular compression system: 8 named modes (`off`, `lite`, `standard`, `aggressive`, `ultra`, `rtk`, `omniglyph`, `stacked`), each backed by a named engine or deterministic pipeline. Documents the OmniGlyph profile system (4 named ceiling profiles: `aggressive`, `balanced`, `coding-safe`, `passthrough`), the LLMLingua-2 optional SLM dependency install path (fail-opens when absent), engine base interface, and validation contract.

**Metadata:**
- tags: compression, engines, modes, omniglyph, llmlingua, pipeline, caveman, rtk
- keywords: compression mode, stacked pipeline, OmniGlyph profile, LLMLingua-2, @atjsh/llmlingua-2, SLM inference, fail-open, validateConfig, caveman engine, coding-safe profile, omniglyph.profile, TinyBERT
- answers: "what compression modes are available in OmniRoute", "how do I enable LLMLingua-2 for ultra-mode compression", "what is the difference between standard and aggressive compression", "how does OmniGlyph handle system prompts and tool schemas", "when does the compression engine fail-open"
- related: COMPRESSION_GUIDE.md, EXTENDING_COMPRESSION.md, RTK_COMPRESSION.md, COMPRESSION_RULES_FORMAT.md
- size: 410 lines

### [COMPRESSION_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/COMPRESSION_GUIDE.md)
**Summary:** Main user-facing guide covering OmniRoute's modular prompt-compression pipeline from selector logic through all 8 modes with measured savings data (15–95%). Explains automatic trigger thresholds, per-combo overrides, the `Dashboard → Context & Cache` configuration surface, and real session examples comparing token counts across compression levels. Covers RTK command-output savings (~80%) and stacked pipeline math (78–95%).

**Metadata:**
- tags: compression, guide, token-savings, auto-trigger, per-combo, configuration, dashboard
- keywords: prompt compression, token savings, auto-trigger threshold, compression mode selector, stacked pipeline savings, combo override, caveman, context cache dashboard, 15-95% savings, 78-95% stacked
- answers: "how do I set up automatic prompt compression in OmniRoute", "how much can compression reduce my token usage", "how do I configure compression differently per routing combo", "what compression mode should I use for long chat sessions", "how do I enable auto-trigger compression at a token threshold"
- related: COMPRESSION_ENGINES.md, RTK_COMPRESSION.md, EXTENDING_COMPRESSION.md, CONTEXT_EDITING.md
- size: 601 lines

### [COMPRESSION_LANGUAGE_PACKS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/COMPRESSION_LANGUAGE_PACKS.md)
**Summary:** Documents the language-specific rule packs for the Caveman compression engine, covering 7 shipped languages (Portuguese, Spanish, German, French, Italian, Japanese, plus shared boundaries). Explains the pack directory structure, `SHARED_BOUNDARIES` cross-language protection patterns (code blocks, paths, errors, URLs), and how to author preserve patterns. English built-in rules remain the fallback.

**Metadata:**
- tags: compression, language-packs, caveman, i18n, rule-packs, multilingual
- keywords: Caveman language pack, Portuguese compression, Spanish compression, SHARED_BOUNDARIES, preservePatterns, code block protection, multilingual compression, custom preserve patterns, language pack directory
- answers: "how do I enable Spanish or German compression rules in OmniRoute", "how does compression avoid mangling code blocks or file paths", "how do I add a new language pack for Caveman compression", "what shared boundary patterns protect code and errors from compression"
- related: COMPRESSION_ENGINES.md, COMPRESSION_RULES_FORMAT.md, EXTENDING_COMPRESSION.md
- size: 157 lines

### [COMPRESSION_RULES_FORMAT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/COMPRESSION_RULES_FORMAT.md)
**Summary:** Canonical reference for the JSON schema (draft 2020-12) used by both Caveman rule packs and RTK command-filter files. Covers Caveman pack structure (replacements, preserve patterns), RTK filter fields (`dropPatterns`, `includePatterns`, `matchOutput`, `unless`, `truncateLineAt`, `onEmpty`, `tests[]`), project-filter trust model (SHA-256 hash file), and validation gates (built-in filters fail-fast, custom filters fail-open with diagnostics).

**Metadata:**
- tags: compression, rules, schema, caveman, rtk, custom-filters, json-schema
- keywords: compression rule format, JSON schema 2020-12, _schema.json, RTK filter DSL, dropPatterns, matchOutput, unless guard, trust hash, preserve.errorPatterns, inline tests, rule pack validation
- answers: "what is the format for writing a custom compression rule pack", "how do I write an RTK filter that preserves error lines but drops noise", "how do I trust a project-local RTK filter file", "what fields are available in the RTK filter JSON DSL"
- related: COMPRESSION_ENGINES.md, COMPRESSION_LANGUAGE_PACKS.md, RTK_COMPRESSION.md, EXTENDING_COMPRESSION.md
- size: 195 lines

### [CONTEXT_EDITING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/CONTEXT_EDITING.md)
**Summary:** Documents Delegated Context Editing, a Claude-only complement to local compression engines where OmniRoute injects a `context_management.edits[]` body parameter asking the Anthropic provider to clear stale tool-use/tool-result blocks server-side. Covers the 400-fallback (strip param and retry once when the error matches `/context[_-]management|context editing/i`), telemetry tagging (`engine: "context-editing"`), and a clear comparison table vs. local engines.

**Metadata:**
- tags: compression, context-editing, anthropic, claude, server-side, tool-use, fallback
- keywords: delegated context editing, clear_tool_uses, context_management.edits, Anthropic Messages body injection, 400-fallback retry, contextEditing.enabled, engine context-editing, anthropic-compatible-cc relay, tool-result pruning
- answers: "how does Delegated Context Editing differ from Caveman or RTK compression", "which providers support context editing in OmniRoute", "how does OmniRoute recover when context editing causes a 400 error", "can I use context editing and local compression at the same time"
- related: COMPRESSION_ENGINES.md, RTK_COMPRESSION.md, COMPRESSION_GUIDE.md
- size: 198 lines

### [EXTENDING_COMPRESSION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/EXTENDING_COMPRESSION.md)
**Summary:** Developer guide for OmniRoute's 3 compression extension points: (1) registering a custom engine via the engine base interface, (2) shipping a new language pack, (3) composing stacked pipelines with explicit order rationale. Covers the `validateConfig` contract, stackability flags, `stackPriority` ordering, the output-styles i18n matrix test gate, and warns against bad pipeline orders (e.g. Lite before RTK breaks RTK pattern matching).

**Metadata:**
- tags: compression, extension, custom-engine, language-pack, stacked-pipeline, plugin, developer
- keywords: compression extension points, custom compression engine, engine base interface, stackPriority, stackable flag, output-styles i18n matrix test, language pack authoring, SHARED_BOUNDARIES override, Lite before RTK, pipeline order rationale
- answers: "how do I write a custom compression engine for OmniRoute", "how do I add a new language to Caveman compression", "how do I build a stacked compression pipeline with my own engines", "what test gate must pass for a new language pack"
- related: COMPRESSION_ENGINES.md, COMPRESSION_RULES_FORMAT.md, COMPRESSION_LANGUAGE_PACKS.md, RTK_COMPRESSION.md
- size: 649 lines

### [RTK_COMPRESSION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/compression/RTK_COMPRESSION.md)
**Summary:** Technical reference for the RTK engine, OmniRoute's command-aware compression engine for terminal/tool output (49 built-in filters across 8 categories: git, test, build, package, shell, docker, infra, generic). Covers filter resolution priority (project > global > built-in), the trust-gate model (SHA-256 hashes via `.rtk/trust.json`), RTK TOML schema v1 compatibility (field-level mapping and known gaps), per-filter and engine-wide line deduplication, line grouping, and JS/TS code comment stripping.

**Metadata:**
- tags: compression, rtk, command-output, terminal, tool-output, filters, coding-agent
- keywords: RTK compression, command detector, 49 built-in filters, filter resolution order, trust gate, .rtk/trust.json, RTK TOML schema v1, deduplicateThreshold, enableGrouping, stripCodeComments, applyToCodeBlocks, GCF headroom engine, 60-90% savings
- answers: "how does RTK compression reduce test and build log token usage", "how do I write a custom RTK filter for my own CLI tools", "how do I trust a project-local .rtk/filters.toml file", "what is the difference between RTK TOML schema v1 and full RTK compatibility", "how do I strip comments from code blocks in RTK"
- related: COMPRESSION_ENGINES.md, COMPRESSION_RULES_FORMAT.md, COMPRESSION_GUIDE.md, EXTENDING_COMPRESSION.md
- size: 718 lines

## Frameworks & Integrations

### [A2A-SERVER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/A2A-SERVER.md)
**Summary:** Documents OmniRoute's implementation of the Agent-to-Agent (A2A) Protocol v0.3 across two surfaces: serving as a capability provider exposing discovery (`/.well-known/agent.json`) and task execution (`/api/a2a/tasks/`), and acting as an outbound client invoking remote A2A agents. Details streaming SSE task lifecycles, capability advertisements, and the A2A SDK client wrapper.

**Metadata:**
- tags: frameworks, a2a, protocol, agents, multi-agent, discovery, sse
- keywords: A2A protocol, Agent-to-Agent, agent.json, task lifecycle, streaming SSE tasks, a2aClient, agent discovery, multi-agent orchestration
- answers: "how does OmniRoute implement the Agent-to-Agent protocol", "how do external agents discover OmniRoute capabilities via A2A", "how to call remote A2A agents using OmniRoute client"
- related: ACP.md, AGENT_PROTOCOLS_GUIDE.md, CLOUD_AGENT.md
- size: 299 lines

### [ACP.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/ACP.md)
**Summary:** Architectural guide for the Agent Client Protocol (ACP), which enables OmniRoute to spawn local CLI binaries (Claude Code, Codex CLI, Aider) as child processes to serve inference via a "CLI-as-backend" transport. Explains NDJSON stdio framing, process pool lifecycle management, stream reconstruction, and failure recovery.

**Metadata:**
- tags: frameworks, acp, cli, transport, process-pool, ndjson, stdio
- keywords: Agent Client Protocol, ACP transport, CLI-as-backend, stdio NDJSON, process pool manager, spawn agent, stream reconstruction
- answers: "what is ACP in OmniRoute", "how to use local CLI tools as backend providers via ACP", "how does OmniRoute manage CLI agent child processes"
- related: AGENT_PROTOCOLS_GUIDE.md, CLI-INTEGRATIONS.md, CLAUDE-CODE-CONFIGURATION.md
- size: 562 lines

### [AGENT_PROTOCOLS_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/AGENT_PROTOCOLS_GUIDE.md)
**Summary:** Comparative reference matrix distinguishing OmniRoute's three agent surfaces: A2A (peer HTTP/SSE agent network), ACP (local CLI subshell execution), and Cloud Agents (background asynchronous task delegation to cloud coding bots). Provides a decision rubric, authentication comparison, and architecture interaction diagrams.

**Metadata:**
- tags: frameworks, protocols, comparison, a2a, acp, cloud-agent, architecture
- keywords: agent protocols, protocol comparison, A2A vs ACP vs Cloud Agents, agent surface selection, transport matrix, agent lifecycle
- answers: "what are the differences between A2A, ACP, and Cloud Agents in OmniRoute", "which agent protocol should I use for my integration", "how do agent protocols map to backend services"
- related: A2A-SERVER.md, ACP.md, CLOUD_AGENT.md
- size: 287 lines

### [AGENTBRIDGE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/AGENTBRIDGE.md)
**Summary:** Complete documentation for OmniRoute's MITM proxy that intercepts HTTPS traffic from 10 popular IDE AI coding agents (including Antigravity, Kiro, Copilot, Codex, Cursor, Zed, Claude Code) and reroutes it into OmniRoute's routing engine. Details dynamic CA certificate generation, loopback proxy chaining, port mapping, and traffic capture modes.

**Metadata:**
- tags: frameworks, agentbridge, mitm, proxy, ide, interception, traffic
- keywords: AgentBridge, MITM proxy, IDE agent interception, root CA cert, HTTPS interception, proxy chaining, Copilot intercept, Cursor proxy
- answers: "how does AgentBridge intercept IDE AI traffic", "how do I install the AgentBridge root certificate", "which IDE AI coding tools are supported by AgentBridge"
- related: TRAFFIC_INSPECTOR.md, CLI-INTEGRATIONS.md, STEALTH_GUIDE.md
- size: 559 lines

### [AGENT-SKILLS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/AGENT-SKILLS.md)
**Summary:** Documentation catalog for OmniRoute's 45 structured SKILL.md files designed to teach external AI agents, MCP clients, and A2A orchestrators how to consume OmniRoute's REST and CLI surfaces. Details the skill catalog schema, generator pipeline (`npm run skills:generate`), validation tests, and context ingestion formats.

**Metadata:**
- tags: frameworks, agent-skills, catalog, documentation, mcp, prompt-injection
- keywords: Agent Skills, SKILL.md catalog, skill generator, agent context, MCP tools agent skills, documentation injection, skills parity
- answers: "what are Agent Skills in OmniRoute", "how do I generate or update SKILL.md files for agents", "what is the difference between Agent Skills and Omni Skills"
- related: SKILLS.md, MCP-SERVER.md, A2A-SERVER.md
- size: 318 lines

### [CLOUD_AGENT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/CLOUD_AGENT.md)
**Summary:** Guide for managing asynchronous background tasks dispatched to remote cloud coding agents (Codex Cloud, Cursor Cloud, Devin, Jules). Details task creation, polling lifecycles, webhook event streaming, artifact retrieval, and unified status aggregation under `/api/v1/agents/tasks/`.

**Metadata:**
- tags: frameworks, cloud-agent, async-tasks, devin, cursor-cloud, remote-agents
- keywords: Cloud Agents, async agent tasks, Devin, Cursor Cloud, Jules, task polling, task lifecycle, webhook notifications, artifact retrieval
- answers: "how do I dispatch coding tasks to Cloud Agents in OmniRoute", "how does OmniRoute track asynchronous agent jobs", "what cloud coding agents are supported"
- related: AGENT_PROTOCOLS_GUIDE.md, A2A-SERVER.md, WEBHOOKS.md
- size: 394 lines

### [EMBEDDED-SERVICES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/EMBEDDED-SERVICES.md)
**Summary:** Deep architectural reference for the four specialized micro-services embedded within the OmniRoute runtime: 9Router (multi-provider upstream failover proxy), CLIProxyAPI (tool translation proxy), Mux (multi-stream response multiplexer), and Bifrost (high-throughput SSE gateway). Covers lifecycle orchestration, port bindings, inter-service IPC, and debugging.

**Metadata:**
- tags: frameworks, embedded-services, architecture, 9router, cliproxyapi, mux, bifrost
- keywords: embedded services, 9Router, CLIProxyAPI, Mux, Bifrost, internal services, process lifecycle, multi-stream multiplexing, proxy architecture
- answers: "what are the embedded services inside OmniRoute", "how does 9Router handle provider failover", "what is the role of Bifrost and Mux in request handling"
- related: OPEN_SSE_ARCHITECTURE.md, ARCHITECTURE.md, RESILIENCE_GUIDE.md
- size: 890 lines

### [EVALS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/EVALS.md)
**Summary:** Explains OmniRoute's automated evaluation framework used to benchmark routing configurations, judge provider response quality, and gate releases. Covers the bundled "golden set" test suites, custom evaluation suite authoring, pass/fail heuristics, latency tracking, and dashboard evaluation tabs.

**Metadata:**
- tags: frameworks, evals, benchmarks, quality-assurance, testing, metrics
- keywords: evaluation framework, evals runner, golden sets, routing benchmarks, quality scoring, eval_runs, automated testing, provider validation
- answers: "how do I run evaluations against OmniRoute providers", "how to create a custom eval suite", "how are eval results and latencies tracked in the database"
- related: AUTO-COMBO.md, FREE_PROVIDER_RANKINGS.md, USER_GUIDE.md
- size: 251 lines

### [GAMIFICATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/GAMIFICATION.md)
**Summary:** Exhaustive 1082-line reference for OmniRoute's gamification, achievements, and leaderboard engine. Details XP calculation formulas, 40+ unlockable badges across routing and cost optimization milestones, streaks, SQLite schema (`gamification_events`, `user_achievements`), and dashboard leaderboard components.

**Metadata:**
- tags: frameworks, gamification, achievements, badges, leaderboards, xp, engagement
- keywords: gamification engine, badges, XP leveling, achievements system, streak tracking, leaderboards, cost savings milestones, gamification API
- answers: "how does the gamification and achievement system work", "what badges can be unlocked in OmniRoute", "how are XP and leveling calculated"
- related: USER_GUIDE.md, COST_TRACKING.md, DATABASE_GUIDE.md
- size: 1081 lines

### [LOCAL_CORPUS_CONTEXT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/LOCAL_CORPUS_CONTEXT.md)
**Summary:** Explains the Local Corpus context source that indexes local directories of text/code files into a bounded in-memory search index for MCP tools. Covers file type filtering (ignoring binary/NUL files), chunking mechanics (~4,000 characters per chunk), read limits (400 lines), and MCP tool operations (`local_corpus_search`, `local_corpus_status`).

**Metadata:**
- tags: frameworks, local-corpus, context, mcp, search, indexing, rag
- keywords: local corpus, text indexing, local codebase search, MCP context tools, chunking strategy, local_corpus_search, in-memory index
- answers: "how do I use local files as a context source for LLMs", "how does OmniRoute index local folders", "what file types are supported by Local Corpus"
- related: MCP-SERVER.md, NOTION_CONTEXT.md, OBSIDIAN_CONTEXT.md
- size: 92 lines

### [LOG-EXPORT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/LOG-EXPORT.md)
**Summary:** Operational guide for continuous, incremental log streaming from OmniRoute's SQLite database to external analytics destinations (Google BigQuery, AWS S3, Datadog, Webhook endpoints). Covers cursor-based pagination, batching configurations, retry backoff, schema mapping, and log deduplication via `insertId`.

**Metadata:**
- tags: frameworks, logging, export, analytics, bigquery, s3, datadog, ops
- keywords: log export, continuous export, BigQuery logging, S3 log export, Datadog streaming, call_logs export, deduplication, incremental sync
- answers: "how do I stream OmniRoute logs to BigQuery or S3", "how does incremental log export work", "how to configure external log destinations"
- related: DATABASE_GUIDE.md, USAGE_QUOTA_GUIDE.md, WEBHOOKS.md
- size: 222 lines

### [MCP-SERVER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/MCP-SERVER.md)
**Summary:** Comprehensive guide for OmniRoute's Model Context Protocol (MCP) server exposing 110 unique tools across routing, memory, context sources, and proxy management. Details stdio and SSE transport setup, client configuration (Claude Desktop, Cursor, Zed), tool schema catalog, and authorization scoping.

**Metadata:**
- tags: frameworks, mcp, model-context-protocol, tools, stdio, sse, integrations
- keywords: MCP server, Model Context Protocol, 110 MCP tools, Claude Desktop config, Cursor MCP, SSE transport, stdio transport, tool registry
- answers: "how do I connect Claude Desktop to OmniRoute MCP server", "what tools are provided by OmniRoute MCP", "how to configure MCP transports"
- related: AGENT-SKILLS.md, SKILLS.md, MEMORY.md
- size: 471 lines

### [MEMORY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/MEMORY.md)
**Summary:** Complete 1120-line architecture and operational guide for OmniRoute's persistent long-term memory engine. Explains vector embeddings with int8 quantization, semantic retrieval pipelines, automatic memory extraction from chat streams, memory consolidation/decay algorithms, and SQLite storage tables.

**Metadata:**
- tags: frameworks, memory, embeddings, vector-search, quantization, rag, persistence
- keywords: memory system, long-term memory, vector embeddings, int8 quantization, semantic search, memory extraction, memory decay, cosine similarity
- answers: "how does OmniRoute's persistent memory system work", "how are embeddings and memory quantized", "how to enable and configure semantic memory search"
- related: MCP-SERVER.md, LOCAL_CORPUS_CONTEXT.md, DATABASE_GUIDE.md
- size: 1120 lines

### [NOTION_CONTEXT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/NOTION_CONTEXT.md)
**Summary:** Documents the Notion Context Source integration allowing LLMs to search and retrieve pages and databases from connected Notion workspaces via 6 MCP tools. Covers OAuth and internal integration token setup, page block parsing, permission scoping, and cache invalidation.

**Metadata:**
- tags: frameworks, notion, context, mcp, integration, workspace, search
- keywords: Notion context, Notion integration, Notion API key, Notion MCP tools, search Notion pages, workspace sync, document retrieval
- answers: "how do I connect Notion as a context source in OmniRoute", "what MCP tools are available for Notion", "how to configure Notion API permissions"
- related: OBSIDIAN_CONTEXT.md, LOCAL_CORPUS_CONTEXT.md, MCP-SERVER.md
- size: 132 lines

### [OBSIDIAN_CONTEXT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/OBSIDIAN_CONTEXT.md)
**Summary:** Guide for integrating Obsidian markdown knowledge vaults with OmniRoute using Local REST API plugins and WebDAV remote sync via 22 MCP tools. Details vault indexing, frontmatter metadata parsing, bidirectional link graph traversal, and document search workflows.

**Metadata:**
- tags: frameworks, obsidian, context, mcp, markdown, notes, webdav
- keywords: Obsidian context, Obsidian vault, Local REST API, WebDAV sync, 22 Obsidian tools, link graph search, markdown notes context
- answers: "how do I connect my Obsidian vault to OmniRoute", "how to search Obsidian notes via MCP tools", "how does Obsidian WebDAV sync work"
- related: NOTION_CONTEXT.md, LOCAL_CORPUS_CONTEXT.md, MCP-SERVER.md
- size: 192 lines

### [OPEN_SSE_ARCHITECTURE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/OPEN_SSE_ARCHITECTURE.md)
**Summary:** Deep architectural overview of the `open-sse/` workspace package (~1,440 TypeScript files) powering OmniRoute's core request execution engine. Explains the executor pipeline, cross-protocol translation layer (OpenAI, Anthropic, Gemini), stream multiplexing, token counting, and custom hooks.

**Metadata:**
- tags: frameworks, open-sse, architecture, streaming, translation, executors, pipeline
- keywords: open-sse architecture, request pipeline, protocol translation, stream multiplexing, executor pattern, token counting, SSE engine
- answers: "how does the open-sse streaming engine work", "where are protocol translations implemented in open-sse", "how does OmniRoute handle SSE chunk streaming"
- related: ARCHITECTURE.md, EMBEDDED-SERVICES.md, REPOSITORY_MAP.md
- size: 577 lines

### [OPENCODE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/OPENCODE.md)
**Summary:** Setup and integration guide for connecting the OpenCode AI coding client to OmniRoute. Explains automatic config generation (`~/.config/opencode/opencode.json`), using `@omniroute/opencode-provider`, model catalog mapping, and troubleshooting double-suffixed `/v1/v1/` routing errors.

**Metadata:**
- tags: frameworks, opencode, cli, integration, configuration, client
- keywords: OpenCode integration, opencode.json, @omniroute/opencode-provider, OpenCode setup, model mapping, 404 double v1 fix
- answers: "how do I configure OpenCode to use OmniRoute", "how does the OpenCode provider package work", "how to fix OpenCode connection errors"
- related: CLI-INTEGRATIONS.md, SETUP_GUIDE.md, TROUBLESHOOTING.md
- size: 166 lines

### [PLAYGROUND_STUDIO.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/PLAYGROUND_STUDIO.md)
**Summary:** Documents Playground Studio, the unified multi-model testing workspace in `/dashboard/playground`. Details side-by-side model comparison, real-time TTFT and throughput metrics, prompt improvement assistant (`promptImprover.ts`), code snippet generation (`codeExport.ts`), and preset management.

**Metadata:**
- tags: frameworks, playground, studio, testing, comparison, metrics, prompts
- keywords: Playground Studio, multi-model comparison, TTFT metrics, prompt improver, code export, preset manager, streaming testing
- answers: "how do I compare multiple models side-by-side in OmniRoute", "how does the Playground prompt improver work", "how to export code snippets from Playground"
- related: SEARCH_TOOLS_STUDIO.md, USER_GUIDE.md, FEATURES.md
- size: 213 lines

### [PLUGIN_MARKETPLACE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/PLUGIN_MARKETPLACE.md)
**Summary:** Architecture and operations manual for OmniRoute's Plugin Marketplace and runtime loader. Explains plugin discovery from npm, manifest schema validation (`manifest.ts`), sandboxed execution, permission granting (network, filesystem, db), and lifecycle hooks.

**Metadata:**
- tags: frameworks, plugins, marketplace, runtime, sandbox, manifest, extensions
- keywords: Plugin Marketplace, plugin loader, plugin manifest, npm plugins, plugin sandbox, permissions model, plugin lifecycle
- answers: "how does the OmniRoute Plugin Marketplace work", "how to install and manage plugins from the dashboard", "what permissions can plugins request"
- related: PLUGIN_SDK.md, PLUGINS.md, WEBHOOKS.md
- size: 367 lines

### [PLUGIN_SDK.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/PLUGIN_SDK.md)
**Summary:** Developer SDK documentation for building custom OmniRoute plugins. Explains the TypeScript plugin interface, registering custom route handlers, intercepting request/response pipelines, declaring configuration schemas, and writing unit tests with mock contexts.

**Metadata:**
- tags: frameworks, plugin-sdk, development, api, extensions, typescript
- keywords: Plugin SDK, plugin authoring, create plugin, plugin hooks, route handler registration, pipeline interceptor, plugin testing
- answers: "how do I develop a custom plugin for OmniRoute", "what APIs are exposed by the Plugin SDK", "how to test OmniRoute plugins"
- related: PLUGIN_MARKETPLACE.md, PLUGINS.md, ARCHITECTURE.md
- size: 254 lines

### [PLUGINS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/PLUGINS.md)
**Summary:** User guide for extending the `omniroute` CLI using external commands following the `omniroute-cmd-*` naming convention. Covers discovering, installing, updating, and removing CLI extensions via `omniroute plugin` commands, along with security considerations and publishing to npm.

**Metadata:**
- tags: frameworks, plugins, cli, extensions, npm, commands
- keywords: CLI plugins, omniroute plugin install, omniroute-cmd, CLI extension system, plugin publishing, npm registry search
- answers: "how do I install CLI plugins in OmniRoute", "how to create an omniroute-cmd CLI plugin", "how does CLI plugin resolution work"
- related: PLUGIN_SDK.md, PLUGIN_MARKETPLACE.md, CLI-INTEGRATIONS.md
- size: 121 lines

### [RADAR.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/RADAR.md)
**Summary:** Exhaustive 812-line specification for Radar, OmniRoute's real-time catalog discovery engine for free and no-auth AI models. Explains feed subscription mechanics (`RADAR_FEED_URL`), Ed25519 signature verification, provider capability scanning, SQLite caching, and dynamic Auto-Combo pool hydration.

**Metadata:**
- tags: frameworks, radar, free-tier, discovery, catalog, ed25519, feed
- keywords: Radar catalog, free model discovery, signed feed sync, Ed25519 verification, RADAR_FEED_URL, auto-hydration, provider health scans
- answers: "how does OmniRoute discover and update free AI models via Radar", "how to self-host a Radar model feed", "how are Radar feed signatures verified"
- related: FREE_PROVIDER_RANKINGS.md, FREE-TIERS-GUIDE.md, AUTO-COMBO.md
- size: 812 lines

### [SEARCH_TOOLS_STUDIO.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/SEARCH_TOOLS_STUDIO.md)
**Summary:** Documents Search Tools Studio, the unified web search and scraping workspace in `/dashboard/search-tools`. Covers testing search providers (Brave, Tavily, Exa, DuckDuckGo, SearXNG), web page scraping via `/v1/web/fetch`, response size caps (256 KB), and code export.

**Metadata:**
- tags: frameworks, search-tools, studio, scraping, search-providers, web-fetch
- keywords: Search Tools Studio, search providers, web scraping, /v1/web/fetch, Tavily, Brave Search, SearXNG, search testing
- answers: "how do I test search and scraping providers in OmniRoute", "how does Search Tools Studio work", "how to fetch and parse web content via API"
- related: PLAYGROUND_STUDIO.md, MCP-SERVER.md, USER_GUIDE.md
- size: 176 lines

### [SKILLS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/SKILLS.md)
**Summary:** Core architectural guide for the Omni Skills execution framework, which allows LLMs to invoke sandboxed tools directly inside OmniRoute. Details JSON Schema tool parameter validation, JavaScript execution sandboxes, skill registry storage, and integration with the MCP tool catalog.

**Metadata:**
- tags: frameworks, skills, execution, sandboxing, tools, json-schema, mcp
- keywords: Omni Skills, LLM tool execution, skill sandbox, JavaScript VM, tool definitions, JSON schema validation, skill marketplace
- answers: "how does the Omni Skills execution sandbox work", "how to define custom executable skills for LLMs", "how do skills differ from Agent Skills"
- related: AGENT-SKILLS.md, MCP-SERVER.md, PLUGIN_SDK.md
- size: 488 lines

### [TRAFFIC_INSPECTOR.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/TRAFFIC_INSPECTOR.md)
**Summary:** Documents Traffic Inspector, OmniRoute's LLM- and agent-aware HTTPS traffic debugging interface in `/dashboard/tools/traffic-inspector`. Details simultaneous capture from up to 5 sources (inbound HTTP, AgentBridge MITM, outbound provider calls, MCP, SSE chunks), JSON message diffing, and export.

**Metadata:**
- tags: frameworks, traffic-inspector, debugging, mitm, sse, packet-capture, tools
- keywords: Traffic Inspector, live traffic debugger, LLM traffic capture, SSE chunk inspector, request diffing, HAR export, traffic filtering
- answers: "how do I inspect and debug live LLM traffic in OmniRoute", "how does Traffic Inspector capture SSE streams", "how to analyze requests across IDE agents"
- related: AGENTBRIDGE.md, LOG-EXPORT.md, USER_GUIDE.md
- size: 500 lines

### [WEBHOOKS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/frameworks/WEBHOOKS.md)
**Summary:** Guide for configuring outbound event-driven webhooks in OmniRoute. Explains supported event triggers (provider circuit breaker trip/recover, spend quota threshold reached, key created/revoked, eval run completed), HMAC-SHA256 signature verification (`X-OmniRoute-Signature`), retry backoff, and delivery history.

**Metadata:**
- tags: frameworks, webhooks, events, notifications, hmac, integration, ops
- keywords: webhooks, outbound notifications, webhook triggers, HMAC-SHA256 signature, X-OmniRoute-Signature, delivery retry, event payload
- answers: "how do I configure webhooks in OmniRoute", "how to verify webhook signatures using HMAC-SHA256", "what events trigger webhooks"
- related: RESILIENCE_GUIDE.md, USAGE_QUOTA_GUIDE.md, LOG-EXPORT.md
- size: 245 lines

## Security

### [AGENTROUTER_WAF.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/AGENTROUTER_WAF.md)
**Summary:** Documents agentrouter.org's upstream Cloudflare WAF behavior and its sensitivity to specific substrings inside `messages[].content` (Lorem ipsum variants, "language model" alone, "virtual assistant", "Claude, made by Anthropic"). Explains why rapid test bursts (~5 requests in seconds) trigger false-positive 400 blocks and outlines OmniRoute's mitigations: client-side 500ms request spacing via `wafRateLimit.ts` and automated exponential-backoff retry via `WAF_RETRY_CONFIG`.

**Metadata:**
- tags: security, waf, agentrouter, cloudflare, content-filter, rate-limiting, error-handling
- keywords: agentrouter WAF, messages content filter, Lorem ipsum blocked, virtual assistant blocked, language model blocked, 400 Bad Request WAF, burst sensitivity, wafRateLimit.ts, WAF_RETRY_CONFIG, false positive blocking, cooldown window
- answers: "why does agentrouter return 400 Bad Request on test prompts", "what words trigger the agentrouter.org WAF filter", "how does OmniRoute handle Cloudflare WAF blocks on agentrouter", "how long is the cooldown after triggering agentrouter WAF"
- related: RESILIENCE_GUIDE.md, TROUBLESHOOTING.md, BAN_DETECTION.md, PROVIDERS-GUIDE.md
- size: 97 lines

### [BAN_DETECTION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/BAN_DETECTION.md)
**Summary:** Documents OmniRoute's automated detection for permanent account deactivation, termination, and ToS suspensions across upstream AI providers. Explains the 8 built-in case-insensitive error signal substrings (`ACCOUNT_DEACTIVATED_SIGNALS`), runtime custom keyword additions via the security settings UI, and probe-origin isolation where background health probes never mutate production routing states. Connection transitions to terminal `banned` state to prevent wasting retries.

**Metadata:**
- tags: security, ban-detection, account-lifecycle, terminal-state, error-handling, resilience
- keywords: account banned, suspended account, deactivated account, ToS violation, ACCOUNT_DEACTIVATED_SIGNALS, terminal banned state, probe-origin isolation, probeCanDisable, markAccountUnavailable, permanent failure detection, automated account retirement
- answers: "how does OmniRoute detect if an upstream provider account got banned", "what strings trigger the permanent account ban detection", "how do I add custom keywords for account deactivation", "why didn't a health check probe disable my banned account"
- related: RESILIENCE_GUIDE.md, PROVIDERS-GUIDE.md, STEALTH_GUIDE.md, TROUBLESHOOTING.md
- size: 197 lines

### [CLI_TOKEN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/CLI_TOKEN.md)
**Summary:** Details the local authentication mechanism for CLI tools connecting to OmniRoute's loopback interface using a machine-specific token (`x-omniroute-cli-token`). Describes the `HMAC-SHA256(machine-id, salt)` generation scheme with constant-time verification (`timingSafeEqual`), backward compatibility with legacy 32-char SHA-256 prefixes, token rotation via `OMNIROUTE_CLI_SALT`, and multi-user machine hardening (`OMNIROUTE_DISABLE_CLI_TOKEN=true`).

**Metadata:**
- tags: security, authentication, cli-token, machine-id, hmac, loopback, access-control
- keywords: x-omniroute-cli-token, machine token, HMAC-SHA256 auth, getMachineTokenSync, timingSafeEqual, OMNIROUTE_CLI_SALT, OMNIROUTE_DISABLE_CLI_TOKEN, loopback auth, constant-time compare, CLI machine ID
- answers: "how does the CLI authenticate to OmniRoute without an API key", "what is the x-omniroute-cli-token header", "how do I rotate the CLI authentication token", "how do I disable automatic CLI token auth on a shared server"
- related: ROUTE_GUARD_TIERS.md, MANAGEMENT-AUTH.md, CLI_INTEGRATIONS.md
- size: 91 lines

### [COMPLIANCE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/COMPLIANCE.md)
**Summary:** Covers the SQLite-backed compliance audit logging subsystem in OmniRoute, recording administrative actions, authentication attempts, credential modifications, and MCP tool executions. Explains fail-silent background writing to avoid degrading user requests, per-key `noLog: true` flag to suppress request/response body capture for PII compliance, configurable retention windows (`APP_LOG_RETENTION_DAYS`, `CALL_LOG_RETENTION_DAYS`), and export options.

**Metadata:**
- tags: security, compliance, audit-log, privacy, pii, sqlite, retention, logging
- keywords: compliance logging, audit_log table, PII protection, noLog flag, fail-silent audit, APP_LOG_RETENTION_DAYS, CALL_LOG_RETENTION_DAYS, credential audit trail, MCP audit log, data retention policy, sqlite3 dump audit
- answers: "how do I enable audit logging for admin actions in OmniRoute", "how do I prevent prompt contents from being logged for PII compliance", "how long are audit logs kept and how do I change retention", "what events are recorded in the compliance audit log"
- related: COST_TRACKING.md, ROUTE_GUARD_TIERS.md, DATABASE_GUIDE.md
- size: 235 lines

### [CORS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/CORS.md)
**Summary:** Specifies OmniRoute's fail-closed Cross-Origin Resource Sharing (CORS) security architecture. By default, cross-origin browser requests without an explicitly configured allowed origin are rejected; `CORS_ALLOW_ALL=true` permits browser origins by echoing `Access-Control-Allow-Origin` but strictly preserves JWT and route guard authentication requirements. Documents the single per-route CORS exception for `/api/v1/agents/` and dashboard security posture warnings.

**Metadata:**
- tags: security, cors, browser, web-security, headers, access-control, allowlist
- keywords: CORS configuration, fail-closed CORS, CORS_ALLOW_ALL, CORS_ALLOWED_ORIGINS, Access-Control-Allow-Origin, resolveAllowedOrigin, browser preflight, OPTIONS request, agent endpoint CORS, cross-origin policy
- answers: "how do I configure CORS for a web app connecting to OmniRoute", "what happens if I enable CORS_ALLOW_ALL", "can CORS bypass API key authentication in OmniRoute", "why are my browser requests getting CORS errors"
- related: ROUTE_GUARD_TIERS.md, SETUP_GUIDE.md, TROUBLESHOOTING.md
- size: 166 lines

### [EGRESS_POLICY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/EGRESS_POLICY.md)
**Summary:** Documents the egress IP family policy framework that controls whether upstream provider and proxy outbound traffic routes over IPv4, IPv6, or dual-stack auto resolution. Details fail-closed enforcement when an explicit family directive cannot be satisfied (returning `PROXY_FAMILY_UNAVAILABLE` 503), Happy Eyeballs fallback for `auto` mode, database migration schema `099_proxy_family.sql`, and diagnostic steps for IPv6-only or IPv4-only networks.

**Metadata:**
- tags: security, egress, networking, ipv4, ipv6, proxy, routing, ip-family
- keywords: egress IP family, IPv4 only, IPv6 only, dual-stack egress, PROXY_FAMILY_UNAVAILABLE, proxy_registry family column, 099_proxy_family.sql, proxyFamilyResolve, Happy Eyeballs, fail-closed egress, upstream IP routing
- answers: "how do I force OmniRoute to use IPv4 for a specific proxy", "why am I getting PROXY_FAMILY_UNAVAILABLE 503 errors", "how does OmniRoute handle dual-stack IPv4/IPv6 resolution", "how to configure IPv6-only egress for upstream AI providers"
- related: PROXY_GUIDE.md, STEALTH_GUIDE.md, TROUBLESHOOTING.md
- size: 247 lines

### [ERROR_SANITIZATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/ERROR_SANITIZATION.md)
**Summary:** Defines the CWE-209 prevention standards implemented across OmniRoute's client-facing error pathways via `sanitizeErrorMessage` and `buildErrorBody()`. Describes the mandatory removal of internal file system paths, stack traces, and upstream provider secret tokens before sending HTTP responses, alongside input length capping and fail-closed fallbacks. Includes documentation on handling CodeQL `js/stack-trace-exposure` false positives where custom sanitizer functions are not recognized.

**Metadata:**
- tags: security, error-sanitization, cwe-209, information-disclosure, stack-traces, codeql, error-handling
- keywords: error sanitization, CWE-209, sanitizeErrorMessage, buildErrorBody, writeStreamError, stack trace redaction, path masking, CodeQL js/stack-trace-exposure, secret leak prevention, client error formatting
- answers: "how does OmniRoute prevent stack traces from leaking to clients", "what is the standard way to return errors in OmniRoute API routes", "why does CodeQL flag js/stack-trace-exposure on sanitized error paths", "how do I sanitize error messages in custom plugins"
- related: ROUTE_GUARD_TIERS.md, TROUBLESHOOTING.md, API_REFERENCE.md
- size: 219 lines

### [GUARDRAILS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/GUARDRAILS.md)
**Summary:** Technical guide for OmniRoute's 6 built-in safety guardrails (PII anonymization/masking, prompt injection detection, moderation, image vision bridge, audio STT bridge, video frame/audio extraction). Outlines the fail-open architecture where guardrail execution failures record telemetry rather than blocking requests, prompt injection blocking via `INJECTION_GUARD_MODE=block` tested with nightly promptfoo/garak suites, and clarifies caller-declared provenance for the Video Bridge (#11661).

**Metadata:**
- tags: security, guardrails, pii, prompt-injection, moderation, safety, media-bridges, evaluation
- keywords: safety guardrails, PII masking, prompt injection defense, INJECTION_GUARD_MODE, promptfoo red teaming, garak probes, fail-open guardrails, resolveDisabledGuardrails, modalityBridgeVideoSamplingPolicy, audio STT guardrail, video frame extraction
- answers: "how do I enable PII masking on prompts before they reach providers", "how does OmniRoute detect and block prompt injection attacks", "what happens when a guardrail service times out or fails", "how do I run the red-team evaluation suite against guardrails"
- related: ROUTE_GUARD_TIERS.md, ERROR_SANITIZATION.md, AGENTROUTER_WAF.md
- size: 917 lines

### [MITM-TPROXY-DECRYPT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/MITM-TPROXY-DECRYPT.md)
**Summary:** Comprehensive guide to the 5th Traffic Inspector capture mode: Linux-only transparent HTTPS interception using iptables `TPROXY` and policy routing without modifying DNS hosts or proxy environment variables. Covers root/`CAP_NET_ADMIN` prerequisites, dynamic on-the-fly leaf certificate generation with `DynamicCertStore`, transactional iptables rule apply/revert with crash rollback, and loop prevention via `SO_MARK` packet tagging (`bypassMark` != `mark`).

**Metadata:**
- tags: security, mitm, tproxy, transparent-proxy, tls-decryption, traffic-inspector, linux, networking
- keywords: TPROXY capture mode, transparent HTTPS interception, iptables TPROXY, CAP_NET_ADMIN, DynamicCertStore, SO_MARK loop prevention, bypassMark, policy routing, SNI leaf certificate, Linux traffic inspection, native N-API addon
- answers: "how do I set up transparent HTTPS traffic inspection on Linux", "how does TPROXY capture HTTPS without changing proxy settings", "how does OmniRoute prevent infinite routing loops in MITM mode", "what Linux capabilities are required for TPROXY decrypt"
- related: TRAFFIC_INSPECTOR.md, STEALTH_GUIDE.md, ROUTE_GUARD_TIERS.md
- size: 398 lines

### [PUBLIC_CREDS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/PUBLIC_CREDS.md)
**Summary:** Explains OmniRoute's mechanism for embedding public OAuth client IDs and Firebase Web API keys (such as `AIzaSy...` or `GOCSPX-...`) in source code without triggering GitHub Secret Scanning and push protection false positives. Documents the mandatory `open-sse/utils/publicCreds.ts` helper and its `RAW_VALUE_PATTERN` passthrough rules, establishing strict guidelines that this pattern is only for provider-distributed public client identifiers (PKCE flows), never private API secrets.

**Metadata:**
- tags: security, public-creds, secret-scanning, github, oauth, pkce, firebase, credentials
- keywords: public credentials encoding, GitHub Secret Scanning false positive, publicCreds.ts, AIzaSy, GOCSPX-, push protection bypass, PKCE public client ID, Firebase Web API key, obfuscated constants
- answers: "how do I embed a public OAuth client ID without triggering GitHub secret scanning", "why does OmniRoute encode Firebase API keys in source code", "when is it safe to use publicCreds.ts", "what is the policy on embedding upstream API credentials"
- related: SUPPLY_CHAIN.md, SOCKET_DEV_FINDINGS.md, PROVIDERS-GUIDE.md
- size: 141 lines

### [ROUTE_GUARD_TIERS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/ROUTE_GUARD_TIERS.md)
**Summary:** Details OmniRoute's three-tier management API authorization system: Tier 1 LOCAL_ONLY (strict loopback-only for spawn-capable routes to eliminate RCE attacks like GHSA-fhh6-4qxv-rpqj, with a narrow `manage`/`mcp:connect` scope bypass for `/api/mcp/`), Tier 2 ALWAYS_PROTECTED (destructive endpoints like `/api/shutdown` that require JWT even if `requireLogin=false`), and Tier 3 MANAGEMENT. Documents OpenAPI vendor extensions (`x-loopback-only`, `x-always-protected`) and automated CI consistency check scripts.

**Metadata:**
- tags: security, route-guard, authorization, rce-prevention, loopback, tiers, access-control, openapi
- keywords: route guard tiers, LOCAL_ONLY, ALWAYS_PROTECTED, GHSA-fhh6-4qxv-rpqj, spawn-capable routes, loopback check, manage scope carve-out, mcp:connect scope, isLocalOnlyPath, isAlwaysProtectedPath, check-openapi-security-tiers.mjs, x-loopback-only
- answers: "what are the three route guard protection tiers in OmniRoute", "why are certain endpoints blocked with 403 LOCAL_ONLY over tunnels", "how do I allow remote MCP connections without exposing spawn routes", "how do I add a new spawn-capable route safely"
- related: MANAGEMENT-AUTH.md, CLI_TOKEN.md, MCP-SERVER.md, CORS.md
- size: 270 lines

### [SOCKET_DEV_FINDINGS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/SOCKET_DEV_FINDINGS.md)
**Summary:** Public maintainer attestation addressing 6 Socket.dev supply-chain alerts ("AI-detected potential malware") flagged against `omniroute@3.8.5` and resolved in `3.8.6`. Documents each flagged call site (MITM cert installation, macOS Keychain reading, cloud backup sync, embedded services) with technical justifications, introduces the stubbed `omniroute-secure` distribution where sensitive modules throw `featureDisabledError(name)`, and outlines the v4 architectural roadmap to extract these features into optional plugins.

**Metadata:**
- tags: security, supply-chain, socket-dev, false-positives, attestation, omniroute-secure, plugins
- keywords: Socket.dev findings, AI-detected potential malware, supply chain attestation, omniroute-secure, featureDisabledError, cert install stub, keychain-reader stub, cloudSync stub, ninerouter installer stub, v4 plugin roadmap
- answers: "why did Socket.dev flag OmniRoute for potential malware", "what is the omniroute-secure package and how does it differ", "is OmniRoute safe to use in enterprise environments with strict security scans", "what steps were taken to mitigate supply-chain scanner alerts"
- related: SUPPLY_CHAIN.md, ROUTE_GUARD_TIERS.md, PUBLIC_CREDS.md
- size: 242 lines

### [STEALTH_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/STEALTH_GUIDE.md)
**Summary:** Technical guide for OmniRoute's TLS and client fingerprinting layer used to maintain protocol compatibility with provider edges (Cloudflare, JA3/JA4 inspection). Documents the `wreq-js` transport pooling (impersonating Chrome 124/macOS and specialized web-cookie profiles for Claude, Perplexity, Grok, Notion, LMArena), Claude Code compatibility bundle (`claudeCodeFingerprint`, `claudeCodeCCH`, zero-width obfuscation), MITM proxy for Antigravity, and includes a critical ToS ban warning regarding `ANTIGRAVITY_CREDITS=always`.

**Metadata:**
- tags: security, stealth, tls-fingerprint, ja3, ja4, wreq-js, claude-code, antigravity, mitm
- keywords: TLS fingerprinting, JA3 JA4, wreq-js, chrome_124, claudeCodeCCH, zero-width joiner obfuscation, ANTIGRAVITY_CREDITS=always, antigravity-mitm, CLI_FINGERPRINTS, daily-cloudcode-pa.googleapis.com, User-Agent overrides, cliCompatMode
- answers: "how does OmniRoute handle Cloudflare TLS fingerprinting on upstream providers", "what is the risk of setting ANTIGRAVITY_CREDITS=always", "how does Claude Code CLI compatibility mode work", "how do I set up the MITM proxy for Antigravity on Windows or Linux"
- related: BAN_DETECTION.md, RESILIENCE_GUIDE.md, ANTIGRAVITY-ONBOARDING.md, TROUBLESHOOTING.md
- size: 304 lines

### [SUPPLY_CHAIN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/security/SUPPLY_CHAIN.md)
**Summary:** Summarizes the 7 automated supply-chain security gates enforced across OmniRoute's CI/CD pipeline. Details SLSA provenance generation, CycloneDX/syft SBOM generation for npm and Docker artifacts, Trivy container CVE scanning with SARIF reporting and a blocking CRITICAL vulnerability gate, osv-scanner dependency vulnerability ratcheting, and OpenSSF Scorecard evaluations with clear variance and baseline override procedures.

**Metadata:**
- tags: security, supply-chain, sbom, slsa, trivy, cve, osv-scanner, openssf, ci-cd
- keywords: supply chain security, SLSA provenance, SBOM CycloneDX, syft, Trivy CVE scan, blocking CRITICAL gate, osv-scanner ratchet, quality-baseline.json, .trivyignore, OpenSSF Scorecard, vulnerability variance procedure
- answers: "what supply-chain security gates run on OmniRoute PRs", "how do I handle a new CRITICAL CVE reported by Trivy in CI", "where are OmniRoute SBOMs published", "how does the osv-scanner vulnerability ratchet work"
- related: SOCKET_DEV_FINDINGS.md, PUBLIC_CREDS.md, QUALITY_GATE_PLAYBOOK.md
- size: 59 lines

## Reference
Exhaustive/lookup-style docs. When in doubt about any env var, endpoint, flag, or provider identifier, start here.

### [API_REFERENCE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/API_REFERENCE.md)
**Summary:** The authoritative 1777-line reference for every HTTP surface OmniRoute exposes. Covers `/v1/chat/completions`, `/v1/embeddings`, `/v1/models`, streaming SSE event types, management APIs (`/api/settings/`, `/api/stats/`, `/api/v1/relay/`), all custom `X-OmniRoute-*` request/response headers, error codes, and request lifecycle. The primary document for implementers building clients, proxies, or integrations against OmniRoute's API boundary.

**Metadata:**
- tags: reference, api, http, endpoints, streaming, sse, headers, management
- keywords: chat completions, embeddings endpoint, v1 models, X-OmniRoute-Provider, X-OmniRoute-Model, X-OmniRoute-Latency, SSE events, relay chat completions, provider stats API, settings API, request lifecycle, error codes, custom headers, abort signal, prompt tokens, completion tokens
- answers: "what headers does OmniRoute add to responses", "how do I call the embeddings endpoint", "what SSE events does OmniRoute stream", "what management endpoints are available", "how do I look up per-provider request statistics"
- related: ENVIRONMENT.md, FEATURE_FLAGS.md, RELAY_BACKEND_STRATEGY.md, PROVIDER_REFERENCE.md
- size: 1777 lines

### [CLI-TOOLS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/CLI-TOOLS.md)
**Summary:** Reference catalog of 26 CLI coding tools and 10 CLI agent integrations that OmniRoute supports, including Antigravity, Claude Code, Codex CLI, Aider, Continue, Cline, Cursor, and others. For each tool, documents the proxy configuration mechanism (env var, config file, or OAuth), supported transports, and OmniRoute-specific notes. The operational companion to the ACP framework doc for understanding which tools work natively vs. via ACP child-process wrapping.

**Metadata:**
- tags: reference, cli-tools, integrations, coding-assistants, agents, proxy-config
- keywords: agy cli, claude code proxy, codex cli, aider openai base url, continue.dev, cline, cursor proxy, zed, copilot proxy, OPENAI_BASE_URL, ANTHROPIC_BASE_URL, GOOGLE_API_BASE, tool-specific config, NDJSON stdio, child process, CLI agent catalog
- answers: "how do I point Aider at OmniRoute", "what CLI tools does OmniRoute support", "which tools use ACP vs. direct proxy", "how do I configure Claude Code to use OmniRoute as a backend", "what environment variable does each tool use for base URL"
- related: ACP.md, AGENTBRIDGE.md, ENVIRONMENT.md, MCP-SERVER.md
- size: 799 lines

### [EMBEDDINGS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/EMBEDDINGS.md)
**Summary:** Runbook for OmniRoute's embeddings client, covering supported embedding providers, request format, batching behavior, int8 quantization for storage efficiency, and semantic search retrieval. Explains how the memory system uses embeddings internally and how to call `/v1/embeddings` directly for custom RAG pipelines.

**Metadata:**
- tags: reference, embeddings, memory, semantic-search, vector, quantization
- keywords: /v1/embeddings, embedding providers, int8 quantization, batch embeddings, RAG pipeline, semantic retrieval, cosine similarity, vector store, memory embeddings, embedding model selection
- answers: "what embedding providers does OmniRoute support", "how do I generate embeddings through OmniRoute", "how does the memory system use embeddings", "what is int8 quantization in the context of OmniRoute"
- related: API_REFERENCE.md, MEMORY.md, ENVIRONMENT.md
- size: ~80 lines

### [ENVIRONMENT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/ENVIRONMENT.md)
**Summary:** The 1632-line master reference for every environment variable OmniRoute recognizes, organized by subsystem: core server, routing, provider auth, Bifrost, CLIProxyAPI, Radar, memory, MCP, AgentBridge, relay, debug, and deployment. Each variable entry includes type, default, and behavioral description. The single most important file to search when debugging a misconfiguration or setting up a new deployment.

**Metadata:**
- tags: reference, environment-variables, configuration, deployment, subsystems
- keywords: .env configuration, OMNIROUTE_PORT, OMNIROUTE_API_KEY, OMNIROUTE_RELAY_BACKEND, BIFROST_ENABLED, RADAR_FEED_URL, OMNIROUTE_MEMORY_ENABLED, MCP_ENABLED, AGENTBRIDGE_CA_PATH, OPENAI_API_KEY passthrough, DATABASE_URL, DEBUG flags, NODE_ENV, subsystem config, env var index
- answers: "what environment variables does OmniRoute use", "how do I configure the relay backend", "what env var enables the memory system", "where do I set the MCP server port", "how do I enable debug logging for a specific subsystem"
- related: API_REFERENCE.md, FEATURE_FLAGS.md, RELAY_BACKEND_STRATEGY.md, BIFROST.md
- size: 1632 lines

### [FEATURE_FLAGS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/FEATURE_FLAGS.md)
**Summary:** Complete catalog of OmniRoute's runtime feature flags, covering both environment-variable-driven flags and database-persisted flags toggled via the management API. Documents flag names, scopes (global vs. per-provider vs. per-user), default states, and interactions with related subsystems like Radar, AgentBridge, and memory.

**Metadata:**
- tags: reference, feature-flags, runtime-config, toggles, subsystems
- keywords: feature flag catalog, OMNIROUTE_FEATURE_, database flags, flag scopes, per-provider flags, Radar flags, AgentBridge flags, memory flags, runtime toggle, flag API, killswitch
- answers: "what feature flags does OmniRoute expose", "how do I disable a specific subsystem at runtime", "which flags are persisted in the database vs. environment", "how do I toggle Radar discovery", "what is the killswitch for AgentBridge"
- related: ENVIRONMENT.md, API_REFERENCE.md, RADAR.md, AGENTBRIDGE.md
- size: ~120 lines

### [FREE_PROXIES_API.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/FREE_PROXIES_API.md)
**Summary:** API reference for OmniRoute's free-proxy management surface, which lets operators register, test, and rotate free public proxy endpoints for egress diversity. Covers CRUD endpoints under `/api/v1/proxies/free/`, proxy health scoring, rotation strategies, and how proxies interact with per-provider rate limits.

**Metadata:**
- tags: reference, free-proxies, egress, proxy-management, api, rate-limits
- keywords: /api/v1/proxies/free, proxy CRUD, proxy health, rotation strategy, egress diversity, per-provider rate limiting, proxy scoring, proxy pool, public proxy, free egress
- answers: "how do I register a free proxy with OmniRoute", "how does OmniRoute rotate free proxies", "what API manages the proxy pool", "how do proxy health scores work", "how do free proxies interact with provider rate limits"
- related: API_REFERENCE.md, ENVIRONMENT.md, RELAY_BACKEND_STRATEGY.md
- size: ~90 lines

### [FREE_TIERS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/FREE_TIERS.md)
**Summary:** The 332-line audited catalog of every provider's free-tier offering, including recurring monthly quotas (pool-deduped ~1.47B tokens), keyless/NOAUTH endpoints, signup grants, and ToS constraints. Flags providers with conditions (rate limits, KYC, region restrictions) and tracks removed or discontinued free tiers. The primary backing data referenced by the getting-started FREE-TIERS-GUIDE.

**Metadata:**
- tags: reference, free-tier, providers, quota, token-pool, catalog, tos
- keywords: free token quota, NOAUTH providers, recurring-uncapped, signup grant, hasFree flag, KYC requirement, region restriction, provider ToS constraints, discontinued free tier, 1.47B token pool, audited catalog, keyless endpoint
- answers: "how many free tokens does provider X give per month", "which providers require no API key", "what are the terms of service constraints on free tiers", "which free tiers have been discontinued", "what is the total pooled free capacity"
- related: FREE-TIERS-GUIDE.md, PROVIDER_REFERENCE.md, FREE_PROVIDER_RANKINGS.md
- size: 332 lines

### [PROVIDER_PLUGIN_MANIFEST.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/PROVIDER_PLUGIN_MANIFEST.md)
**Summary:** Specifies the JSON-safe provider plugin contract defined in `open-sse/config/providerPluginManifest.ts` and served at `GET /api/v1/provider-plugin-manifest`. Sidecars (Bifrost, CLIProxyAPI, future Go/Rust routers) consume this manifest to import provider metadata without depending on TypeScript executor internals, OAuth flows, or process environment state. Covers manifest structure, ETag-based caching (`Cache-Control: public, max-age=60`), `sidecar.eligible` gating, and a five-phase migration strategy for moving providers off the TypeScript fallback path.

**Metadata:**
- tags: reference, provider-manifest, sidecar, bifrost, cliproxyapi, plugin-contract
- keywords: providerPluginManifest.ts, /api/v1/provider-plugin-manifest, sidecar.eligible, X-OmniRoute-Provider-Manifest-Url, OMNIROUTE_PROVIDER_MANIFEST_URL, ETag caching, 304 Not Modified, provider plugin contract, sidecar migration phases, executor independence, JSON-safe manifest
- answers: "how does Bifrost get provider metadata without importing TypeScript", "what is the provider plugin manifest endpoint", "how do I check if a provider is sidecar-eligible", "how does the manifest caching work", "what is the migration path for adding providers to a sidecar"
- related: RELAY_BACKEND_STRATEGY.md, ENVIRONMENT.md, BIFROST.md, API_REFERENCE.md
- size: 128 lines

### [PROVIDER_REFERENCE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/PROVIDER_REFERENCE.md)
**Summary:** Auto-generated (from `src/shared/constants/providers.ts` via `npm run gen:provider-reference`) exhaustive table of all 356 providers organized by authentication type: No-auth/keyless (including NOAUTH video/image providers), API-key providers, and 24 OAuth providers. Each row includes provider ID, short alias, display name, tags, website, and setup notes. The definitive source for provider IDs, aliases, OAuth flows, and special setup requirements (e.g., Trae JWT, GitLab Duo OAuth app registration, Zed RSA keypair flow).

**Metadata:**
- tags: reference, providers, catalog, oauth, api-key, no-auth, provider-id, alias
- keywords: 356 providers, provider ID, provider alias, no-auth providers, OAuth providers, API-key providers, npm run gen:provider-reference, providers.ts, Trae Cloud-IDE-JWT, GitLab Duo OAuth, Zed hosted models, Kiro ToS, ClinePass, Amazon Q, Antigravity CLI, xAI OAuth, Grok Build, GitHub Copilot, provider setup notes
- answers: "what is the provider ID for Cursor IDE", "which providers support OAuth authentication", "how do I authenticate with GitLab Duo", "what alias does GitHub Copilot use", "how many total providers does OmniRoute support"
- related: PROVIDER_PLUGIN_MANIFEST.md, FREE_TIERS.md, ENVIRONMENT.md, PROVIDERS-GUIDE.md, REMOVED_PROVIDERS.md
- size: ~490 lines

### [RELAY_BACKEND_STRATEGY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/RELAY_BACKEND_STRATEGY.md)
**Summary:** Documents OmniRoute's three relay execution modes for `/api/v1/relay/chat/completions`: `ts` (in-process TypeScript), `bifrost` (force Bifrost gateway), and `auto` (prefer Bifrost with TypeScript fallback on failure). Covers the `OMNIROUTE_RELAY_BACKEND` environment variable, failure telemetry via `x-relay-fallback` headers, cooldown behavior, sidecar health monitoring, and the recommended production baseline (`auto` + `BIFROST_ENABLED=1`).

**Metadata:**
- tags: reference, relay, bifrost, backend-strategy, failover, typescript-relay
- keywords: OMNIROUTE_RELAY_BACKEND, relay modes ts/bifrost/auto, Bifrost failover, x-relay-fallback header, relay cooldown, sidecar health, TypeScript relay fallback, loopback HTTP, relay telemetry, provider plugin contract, p99 latency
- answers: "what are the three relay backend modes", "how do I force OmniRoute to use Bifrost for relay", "what happens when Bifrost is unavailable", "how do I monitor relay fallback rate", "what is the recommended relay configuration for production"
- related: RELAY_TROUBLESHOOTING.md, PROVIDER_PLUGIN_MANIFEST.md, ENVIRONMENT.md, BIFROST.md
- size: 85 lines

### [RELAY_TROUBLESHOOTING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/RELAY_TROUBLESHOOTING.md)
**Summary:** Covers the three production failure modes for Vercel/Deno/Cloudflare relay deployments: undecryptable tokens after key rotation, unrecoverable tokens (key rotated away), and reachable-but-unhealthy relay backends. For each mode, documents the recovery path, including the `POST /api/settings/proxies/[id]/repair-relay` endpoint (which returns `200 {repaired: true, mode: "recovered"}` or `409 {mode: "redeploy"}`), the `relayInfo.repairMode` field on proxy list responses, and when to fall back to the TypeScript relay.

**Metadata:**
- tags: reference, relay, troubleshooting, relay-auth, key-rotation, sidecar-health
- keywords: relay auth failure, key rotation undecryptable, /api/settings/proxies/repair-relay, repairMode, relayAlive, x-relay-fallback, 409 redeploy, relay token recovery, Vercel relay, Deno relay, Cloudflare relay, serverless relay failure, relay health monitoring
- answers: "how do I fix a relay auth failure after key rotation", "what does 409 from repair-relay mean", "how do I check if my relay backend is healthy", "what is the repairMode field in the proxy list", "when should I fall back to the TypeScript relay after a sidecar failure"
- related: RELAY_BACKEND_STRATEGY.md, ENVIRONMENT.md, API_REFERENCE.md
- size: 94 lines

### [REMOVED_PROVIDERS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/reference/REMOVED_PROVIDERS.md)
**Summary:** The durable blocklist of providers removed at their operator's explicit request (currently: `puter` and `theoldllm`). Establishes the legal and operational policy: takedown requests are honored unconditionally, removal covers every OmniRoute surface (executor, registry, env vars, dashboard, tests, CHANGELOG, GitHub issues/PRs), and entries can only return with written operator permission. The regression guard `tests/unit/removed-providers-blocklist.test.ts` enforces this automatically.

**Metadata:**
- tags: reference, removed-providers, legal, policy, blocklist, takedown
- keywords: removed provider blocklist, puter provider removal, theoldllm removal, operator takedown request, do not reintroduce, removed-providers-blocklist.test.ts, provider removal checklist, PR 10210, PR 12440, blocklist policy, surface removal completeness
- answers: "why was provider X removed from OmniRoute", "can I reintroduce a removed provider", "what does full removal cover across OmniRoute surfaces", "how is the provider blocklist enforced in tests", "what is the process for honoring a takedown request"
- related: PROVIDER_REFERENCE.md, FREE_TIERS.md, PROVIDER_PLUGIN_MANIFEST.md
- size: 70 lines

## Ops / Deployment
Operational runbooks, CI/CD pipelines, release mechanics, deployment guides, and container/infrastructure recipes.

### [BRANCH_PROTECTION_MAIN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/BRANCH_PROTECTION_MAIN.md)
**Summary:** Provides the exact `gh api -X PUT` command to configure GitHub branch protection rules on `main`. Enforces required status checks (Quality Ratchet, Quality Gates Extended, and Fast Quality Gates), stale review dismissal, and forbids force pushes to raise OpenSSF Scorecard Branch-Protection posture.

**Metadata:**
- tags: ops, git, github, branch-protection, ci-cd, openssf
- keywords: branch protection rules, gh api branch protection, required status checks, Quality Ratchet, dismiss stale reviews, prevent force pushes, OpenSSF Scorecard
- answers: "how do I configure branch protection on the main branch", "what status checks are required to merge to main", "how do I lift the OpenSSF Scorecard Branch-Protection score"
- related: BRANCHING_MODEL.md, QUALITY_GATE_PLAYBOOK.md, SUPPLY_CHAIN.md
- size: 23 lines

### [BRANCHING_MODEL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/BRANCHING_MODEL.md)
**Summary:** Documents OmniRoute's parallel-cycle git branching and release workflow. Explains why all ongoing development and contributor PRs must target the highest active `release/vX.Y.Z` branch rather than `main`, how release freezing works via the `release-freeze` label, and how releases are squash-merged into `main` and tagged.

**Metadata:**
- tags: ops, git, branching-model, release-workflow, contributing, pr-process
- keywords: parallel release cycles, release branch targeting, release-freeze, squash merge main, git workflow, release tagging, hotfix branching
- answers: "which branch should my pull request target", "how does OmniRoute handle release cycles and freezes", "why should PRs not target the main branch directly"
- related: CONTRIBUTION_GOLDEN_PATH.md, MERGE_TRAIN.md, RELEASE_CHECKLIST.md
- size: 82 lines

### [CONTRIBUTION_GOLDEN_PATH.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/CONTRIBUTION_GOLDEN_PATH.md)
**Summary:** Step-by-step 4-phase contributor workflow guide linked from the pull request template. Covers selecting the active release branch, designing interfaces and error contracts before writing code, writing focused fast unit tests while relying on CI for heavy matrices, and performing a pre-review self-reconciliation checklist.

**Metadata:**
- tags: ops, contributing, pr-guide, code-quality, test-strategy, golden-path
- keywords: contributor golden path, PR preparation checklist, contract design, focused unit tests, reconciliation checklist, pre-commit checks, CI matrix
- answers: "what is the recommended workflow for opening a PR to OmniRoute", "what checks should I run before requesting PR review", "how do I design contracts before implementing features"
- related: BRANCHING_MODEL.md, QUALITY_GATE_PLAYBOOK.md, COVERAGE_PLAN.md
- size: 229 lines

### [COVERAGE_PLAN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/COVERAGE_PLAN.md)
**Summary:** Details the phased test coverage roadmap and ratcheting mechanism for the OmniRoute codebase. Outlines historical baseline metrics (82.58% lines, 84.23% functions, 75.22% branches), targets for Phase 6 (≥85%) and Phase 7 (≥90%), per-module ratchet sequences, and the summary script `test-report-summary.mjs` used in CI quality gates.

**Metadata:**
- tags: ops, testing, code-coverage, quality-ratchet, test-strategy, roadmap
- keywords: test coverage roadmap, coverage thresholds, branch coverage, function coverage, test-report-summary.mjs, quality-baseline.json, per-module coverage ratchet
- answers: "what is OmniRoute's test coverage target", "how is coverage enforced across PRs", "how do I view the summary test coverage report locally"
- related: QUALITY_GATE_PLAYBOOK.md, CONTRIBUTION_GOLDEN_PATH.md, HOMOLOGATION.md
- size: 183 lines

### [DATABASE_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/DATABASE_GUIDE.md)
**Summary:** Comprehensive architectural reference for OmniRoute's embedded SQLite database engine. Details WAL journaling (`busy_timeout=2000`, `synchronous=NORMAL`, 64 MiB cache), AES-256-GCM encryption at rest, 17 core database tables, 167 versioned schema migrations, backup and restore mechanisms, and OS-specific database file locations.

**Metadata:**
- tags: ops, database, sqlite, wal-mode, encryption, schema-migrations, persistence
- keywords: SQLite database, WAL mode, storage.sqlite, AES-256-GCM encryption, DATA_DIR, database migrations, SCHEMA_SQL, busy_timeout, database backup export, db-repair
- answers: "where is the SQLite database stored on Windows and Linux", "how does OmniRoute handle database migrations and backups", "how is data encrypted at rest in the SQLite file", "how do I tune SQLite cache and WAL settings"
- related: SQLITE_RUNTIME.md, REDIS_PRODUCTION_CONFIG.md, MONITORING_GUIDE.md
- size: 659 lines

### [FLY_IO_DEPLOYMENT_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/FLY_IO_DEPLOYMENT_GUIDE.md)
**Summary:** Complete deployment and operations runbook for hosting OmniRoute on Fly.io using `flyctl`. Covers `fly.toml` configuration, persistent Fly Volume provisioning mounted to `/data` (`DATA_DIR=/data`), secret management via `fly secrets`, custom domain setup, scaling, and rolling zero-downtime updates.

**Metadata:**
- tags: ops, deployment, fly-io, cloud, container, volumes, hosting
- keywords: Fly.io deployment, flyctl, fly.toml, persistent volume mounts, DATA_DIR=/data, fly secrets set, custom domain TLS, zero-downtime deployment, health checks
- answers: "how do I deploy OmniRoute to Fly.io", "how do I configure persistent storage volumes on Fly.io", "what environment variables are required in fly.toml"
- related: VM_DEPLOYMENT_GUIDE.md, DOCKER_GUIDE.md, TUNNELS_GUIDE.md
- size: 498 lines

### [HOMOLOGATION.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/HOMOLOGATION.md)
**Summary:** Operational guide for the automated remote homologation test suite (`npm run homolog`) run against staging and VPS environments. Details the 6 verification layers (L0 health/parity, L1 API contracts via httpYac and SSE streaming, L2 provider smoke via promptfoo, L4 UI auth and Playwright flows, and L5 unified CTRF reporting) and automated ephemeral key lifecycle.

**Metadata:**
- tags: ops, testing, homologation, staging, e2e, promptfoo, playwright, ctrf
- keywords: homologation suite, npm run homolog, HOMOLOG_BASE_URL, CTRF report, L0-L5 test layers, httpYac API smoke, promptfoo provider test, ephemeral API keys
- answers: "how do I run the full homologation suite against a staging server", "what test layers does npm run homolog execute", "how do I override the expected homologation version"
- related: QUALITY_GATE_PLAYBOOK.md, RELEASE_CHECKLIST.md, RELEASE_GREEN.md
- size: 104 lines

### [MERGE_TRAIN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/MERGE_TRAIN.md)
**Summary:** Runbook for merge queue management and manual merge trains. Details the automated Mergify merge queue driven by the `queue` label (batches up to 10 PRs with automatic red-build bisection) and provides the manual fallback script `scripts/release/merge-train.sh` along with CI gate tiering across PRs and batches.

**Metadata:**
- tags: ops, git, merge-queue, mergify, merge-train, ci-cd, automation
- keywords: Mergify merge queue, queue label, merge-train.sh, PR batching, bisection, fast gates, HARD quality gates, CI optimization
- answers: "how do I add a PR to the automated merge queue", "how do I run a manual merge train if the merge queue is down", "how does Mergify handle failing PR batches"
- related: BRANCHING_MODEL.md, RELEASE_GREEN.md, QUALITY_GATE_PLAYBOOK.md
- size: 71 lines

### [MONITORING_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/MONITORING_GUIDE.md)
**Summary:** Architecture and operations guide for OmniRoute's 3-layer monitoring and observability system. Covers Layer 1 local system health checks (`/dashboard/health`), Layer 2 provider circuit-breaker and cooldown state metrics (`/dashboard/providers`), Layer 3 Prometheus metrics export, log aggregation, and MCP tool inspection (`omniroute_get_health`).

**Metadata:**
- tags: ops, monitoring, observability, metrics, prometheus, health-checks, circuit-breaker
- keywords: monitoring guide, health checks, /dashboard/health, Prometheus metrics, circuit breaker metrics, cooldown tracking, logging configuration, omniroute_get_health
- answers: "how do I monitor OmniRoute server health and uptime", "how do I scrape Prometheus metrics from OmniRoute", "where can I check provider cooldowns and error rates"
- related: RESILIENCE_GUIDE.md, TROUBLESHOOTING.md, REDIS_PRODUCTION_CONFIG.md
- size: 548 lines

### [PROXY_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/PROXY_GUIDE.md)
**Summary:** In-depth guide for configuring upstream proxies across OmniRoute's 4-level hierarchy (request, connection, provider, and global). Covers HTTP, HTTPS, and SOCKS5 proxy protocols via `undici` ProxyAgent, proxy connection pooling and caching in `proxyDispatcher.ts`, 1proxy free marketplace integration, and regional bypass workflows for restricted geographies.

**Metadata:**
- tags: ops, proxy, networking, undici, socks5, http-proxy, 1proxy, egress
- keywords: upstream proxy, SOCKS5 proxy, HTTP_PROXY, HTTPS_PROXY, proxy hierarchy, proxyDispatcher.ts, 1proxy marketplace, geo-restriction bypass, IP family policy
- answers: "how do I configure a SOCKS5 or HTTPS proxy in OmniRoute", "what is the evaluation order for request vs provider proxies", "how do I bypass regional provider blocks using proxies"
- related: EGRESS_POLICY.md, STEALTH_GUIDE.md, FREE_PROXIES_API.md
- size: 817 lines

### [QUALITY_GATE_PLAYBOOK.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/QUALITY_GATE_PLAYBOOK.md)
**Summary:** Comprehensive catalog and replication playbook for all ~46 automated quality gates in OmniRoute's CI pipeline. Details compliance with OWASP DSOMM L3/L4, SLSA L2/L3, and OpenSSF Scorecard standards, the 24-metric ratchet engine, mutation testing via Stryker, and exact local reproduction commands for every failing gate.

**Metadata:**
- tags: ops, quality-gates, ci-cd, testing, owasp-dsomm, slsa, openssf, stryker
- keywords: quality gate playbook, 24-metric ratchet, OWASP DSOMM, OpenSSF Scorecard, SLSA compliance, mutation testing Stryker, npm run check, gate replication commands
- answers: "what quality gates run on OmniRoute pull requests", "how do I reproduce and fix a failed quality gate locally", "how are security and coverage baselines ratcheted"
- related: QUALITY_GATES.md, COVERAGE_PLAN.md, SUPPLY_CHAIN.md, HOMOLOGATION.md
- size: 316 lines

### [REDIS_PRODUCTION_CONFIG.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/REDIS_PRODUCTION_CONFIG.md)
**Summary:** Production configuration guide for OmniRoute's optional Redis integration. Explains how Redis is utilized via an `ioredis` singleton for distributed rate limiting, auth session caching, and quota storage, key namespacing with `REDIS_KEY_PREFIX`, standalone single-node requirements, and graceful in-memory fallback when Redis is unreachable.

**Metadata:**
- tags: ops, redis, caching, rate-limiting, quota-store, clustering, high-availability
- keywords: Redis configuration, REDIS_URL, REDIS_KEY_PREFIX, ioredis, distributed rate limiting, quota store driver, in-memory fallback, Redis production tuning
- answers: "how do I configure Redis for rate limiting and session caching", "is Redis required to run OmniRoute in production", "what happens if the Redis server goes down"
- related: DATABASE_GUIDE.md, MONITORING_GUIDE.md, ROUTE_GUARD_TIERS.md
- size: 204 lines

### [RELEASE_CHECKLIST.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/RELEASE_CHECKLIST.md)
**Summary:** Step-by-step 6-phase release execution runbook for maintainers. Details the full workflow from version bumping (`/version-bump-cc`) and validation (`npm run check`, `npm run build`), release asset generation (`/generate-release-cc`), VPS staging deployment (`/deploy-vps-both-cc`), npm OIDC Trusted Publishing (`npm stage approve`), and post-release evidence capture.

**Metadata:**
- tags: ops, release-process, maintainers, npm-publish, oidc, deployment, checklist
- keywords: release checklist, version bump, npm Trusted Publishing, OIDC publish, staged approval, release evidence capture, GitHub release, changelog generation
- answers: "what is the complete step-by-step checklist for publishing an OmniRoute release", "how does npm OIDC staged publishing work", "how are release evidence artifacts captured"
- related: RELEASE_GREEN.md, BRANCHING_MODEL.md, HOMOLOGATION.md
- size: 414 lines

### [RELEASE_GREEN.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/RELEASE_GREEN.md)
**Summary:** Explains the 4-part Release-Green toolset used to ensure zero 40-minute release-day surprises. Covers `npm run check:release-green` (full local gate reproduction), the distinction between blocking HARD errors and non-blocking DRIFT warnings, `/green-prs` queue scanner, `/babysit <PR#>` automated CI fixer, and nightly release-green workflows.

**Metadata:**
- tags: ops, release-green, ci-cd, quality-gates, automation, merge-queue
- keywords: check:release-green, release green tooling, HARD vs DRIFT gates, green-prs slash command, babysit PR command, nightly-release-green.yml
- answers: "how do I verify that a release branch is completely green before publishing", "what is the difference between HARD failures and DRIFT warnings in CI", "how do I use /green-prs and /babysit"
- related: MERGE_TRAIN.md, RELEASE_CHECKLIST.md, QUALITY_GATE_PLAYBOOK.md
- size: 99 lines

### [RUNNER_BOX.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/RUNNER_BOX.md)
**Summary:** Infrastructure runbook for the self-hosted GitHub Actions runner pool hosted on the .113 physical server (31 GB RAM, 32 cores, 6 active listeners). Documents concurrency limits on heavy Next.js builds (`omni-build` label on single runner `omniroute-113-5`), the `runner-janitor.sh` cleanup cron, and `KillMode=mixed` systemd configuration to eliminate orphan processes.

**Metadata:**
- tags: ops, ci-runners, infrastructure, github-actions, self-hosted, systemd
- keywords: self-hosted runner pool, .113 server, omni-build label, runner concurrency limit, runner-janitor.sh, KillMode=mixed, tmpfs cleanup, GitHub Actions runner maintenance
- answers: "how is the self-hosted CI runner pool configured", "how are heavy Next.js builds serialized across runners", "how does runner-janitor.sh clean up stale build artifacts"
- related: QUALITY_GATE_PLAYBOOK.md, RELEASE_GREEN.md, HOMOLOGATION.md
- size: 93 lines

### [SQLITE_RUNTIME.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/SQLITE_RUNTIME.md)
**Summary:** Technical documentation on OmniRoute's 5-step SQLite driver resolution and fallback chain. Covers binary loading priorities (bundled `better-sqlite3` → runtime-installed in `~/.omniroute/runtime/` with magic-byte validation → `node:sqlite` → WASM `sql.js`), `OMNIROUTE_SKIP_POSTINSTALL` usage in CI, and single-writer topology limitations (no multi-instance HA).

**Metadata:**
- tags: ops, sqlite, native-modules, binary-fallback, better-sqlite3, sql-js, node-sqlite
- keywords: SQLite driver fallback, better-sqlite3, node:sqlite, sql.js WASM, native binary validation, ELF Mach-O PE magic bytes, OMNIROUTE_SKIP_POSTINSTALL, single-writer database
- answers: "how does OmniRoute resolve the SQLite driver across different operating systems", "what happens if better-sqlite3 fails to compile on installation", "how does binary magic-byte validation work for native addons"
- related: DATABASE_GUIDE.md, REDIS_PRODUCTION_CONFIG.md, TROUBLESHOOTING.md
- size: 96 lines

### [TUNNELS_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/TUNNELS_GUIDE.md)
**Summary:** Complete operator guide for configuring external access via built-in in-process tunnel backends. Covers Cloudflare Quick Tunnels (`*.trycloudflare.com`) and named stable tunnels, ngrok, and Tailscale Funnel integrations, binary auto-installation with SHA256 integrity verification, and common use cases such as public OAuth callback handling.

**Metadata:**
- tags: ops, tunnels, cloudflare, ngrok, tailscale, remote-access, webhooks, oauth
- keywords: tunnels guide, Cloudflare tunnel, cloudflared, ngrok, Tailscale Funnel, trycloudflare, OAuth callback URL, tunnel auto-install, remote access
- answers: "how do I expose OmniRoute to the public internet using Cloudflare or ngrok", "how do I set up a public endpoint for OAuth provider callbacks", "how do in-process tunnel backends manage binaries"
- related: ROUTE_GUARD_TIERS.md, REMOTE-MODE.md, VM_DEPLOYMENT_GUIDE.md
- size: 336 lines

### [VM_DEPLOYMENT_GUIDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/ops/VM_DEPLOYMENT_GUIDE.md)
**Summary:** End-to-end production deployment guide for hosting OmniRoute on standard Linux Virtual Private Servers (Ubuntu 24.04 LTS). Covers VM sizing across cloud providers (Akamai, DigitalOcean, Vultr, Hetzner, AWS Lightsail), UFW firewall hardening, Docker CE setup, nginx reverse proxy configuration, Cloudflare DNS and SSL/TLS proxying.

**Metadata:**
- tags: ops, deployment, vps, ubuntu, docker, nginx, cloudflare, production
- keywords: Linux VM deployment, Ubuntu 24.04, Docker CE, nginx reverse proxy, UFW firewall, Cloudflare SSL/TLS, VPS sizing, production deployment runbook
- answers: "how do I deploy OmniRoute on a Linux VPS with Docker and nginx", "what are the minimum hardware requirements for hosting OmniRoute on a VPS", "how do I configure Cloudflare SSL and DNS for OmniRoute"
- related: DOCKER_GUIDE.md, contrib/vps/README.md, FLY_IO_DEPLOYMENT_GUIDE.md
- size: 435 lines

### [contrib/podman/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/contrib/podman/README.md)
**Summary:** Guide for running OmniRoute with Podman Compose or systemd Quadlet on Linux, macOS, and Windows. Details multi-target container builds (`runner-base`, `runner-web`, `runner-cli`), rootless Quadlet service management via `systemctl --user`, secret mounting via `.env`, and differences between native Linux engines and Podman Machine VMs.

**Metadata:**
- tags: ops, podman, quadlet, systemd, rootless, containers, podman-compose
- keywords: Podman deployment, Podman Compose, Quadlet systemd, rootless containers, runner-base, runner-web, runner-cli, podman build, systemctl --user
- answers: "how do I run OmniRoute using Podman and systemd Quadlets", "how do I build rootless Podman container images for OmniRoute", "what is the difference between Linux Podman and Podman Machine on macOS/Windows"
- related: DOCKER_GUIDE.md, contrib/vps/README.md, VM_DEPLOYMENT_GUIDE.md
- size: 195 lines

### [contrib/vps/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/contrib/vps/README.md)
**Summary:** Deployment bundle and instructions for running a hardened, headless OmniRoute server on a Linux VPS. Explains how to build the headless `runner-base` Docker image from release checkouts, configure production secrets (JWT, API keys, WS bridge), bind the dashboard strictly to loopback, and access management features via SSH tunneling.

**Metadata:**
- tags: ops, vps, headless, docker-compose, security-hardening, ssh-tunnel
- keywords: headless VPS deployment, runner-base image, loopback dashboard, SSH port forwarding, production secrets, docker compose vps, minimal container
- answers: "how do I deploy a minimal headless OmniRoute instance on a VPS", "how do I securely access the OmniRoute dashboard over an SSH tunnel", "how do I generate and manage production secrets for a VPS deployment"
- related: VM_DEPLOYMENT_GUIDE.md, DOCKER_GUIDE.md, contrib/podman/README.md
- size: 151 lines

### [docker/vnc-browser/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docker/vnc-browser/README.md)
**Summary:** Documents the isolated browser-login Chromium container used for interactive web-cookie authentication flows. Explains how OmniRoute spawns containerized Chromium sessions with Chrome DevTools Protocol (CDP) bridges on loopback to harvest declared credentials for providers without exposing raw browser sessions to external networks.

**Metadata:**
- tags: ops, docker, vnc, browser-login, chromium, cdp, web-cookies, credentials
- keywords: browser-login container, VNC browser, CDP bridge, Chrome DevTools Protocol, credential harvesting, omniroute-vnc-chromium, /api/vnc-session, isolated Chromium
- answers: "how does OmniRoute handle interactive browser logins in Docker", "how does the VNC Chromium container harvest provider credentials via CDP", "how do I configure timeouts and profile persistence for VNC browser logins"
- related: WEB-COOKIE-GUIDE.md, ROUTE_GUARD_TIERS.md, PROVIDERS-GUIDE.md
- size: 69 lines

### [electron/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/electron/README.md)
**Summary:** Architecture and developer reference for OmniRoute's Electron desktop application wrapper. Details the main process lifecycle, preload IPC bridge utilizing the disposer pattern, cold-start `waitForServer()` HTTP polling, Content Security Policy header enforcement, and zero-re-render React state synchronization via `useSyncExternalStore`.

**Metadata:**
- tags: ops, electron, desktop-app, architecture, ipc, react-hooks, packaging
- keywords: Electron desktop app, main process, preload IPC bridge, waitForServer polling, disposer pattern, useSyncExternalStore, Electron CSP, electron-builder
- answers: "how is the OmniRoute Electron desktop application structured", "how does the Electron main process manage the Next.js server lifecycle", "how does secure IPC communication work in the desktop app"
- related: ELECTRON_GUIDE.md, PWA_GUIDE.md, SETUP_GUIDE.md
- size: 278 lines

## Skills
CLI and Agent REST capability manifests and command references, located under `skills/`. Includes 21 `cli-*` modules for the `omniroute` command line, 23 `omni-*` modules providing OpenAI-compatible REST capabilities for AI agents, external integrations (`config-codex-cli`, `ponytail`), and the central skills system index.

### [skills/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/README.md)
**Summary:** Master index and architectural overview of OmniRoute's Agent Skills subsystem. Explains how AI agents (Claude Desktop, Cursor, Cline, Continue) discover and consume OmniRoute capabilities via OpenAI-compatible REST manifests and CLI command suites, establishing standard entry points (`omni-auth/SKILL.md` for REST and `cli-serve/SKILL.md` for CLI).

**Metadata:**
- tags: skills, agent-skills, architecture, cli, rest-api, manifests, entry-points
- keywords: agent skills, drop-in skills, skill manifests, OpenAI compatibility, CLI skills, REST skills, agent integration, skill discovery
- answers: "what are OmniRoute agent skills and how do AI agents consume them", "what is the entry point skill for REST API or CLI access", "how are CLI and REST skills structured in OmniRoute"
- related: skills/omni-auth/SKILL.md, skills/cli-serve/SKILL.md, docs/architecture/README.md
- size: 91 lines

### [skills/cli-a2a/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-a2a/SKILL.md)
**Summary:** CLI command reference for interacting with OmniRoute's Agent-to-Agent (A2A) server. Documents subcommands for dispatching tasks, inspecting skill execution history, streaming real-time agent output, viewing logs, and testing the JSON-RPC 2.0 inter-agent protocol.

**Metadata:**
- tags: skills, cli, a2a, agent-to-agent, json-rpc, tasks, streaming
- keywords: omniroute a2a, a2a tasks, a2a send, a2a stream, a2a logs, agent protocol, JSON-RPC 2.0 CLI
- answers: "how do I send tasks to the OmniRoute A2A server from the CLI", "how do I stream agent execution logs via command line", "how do I inspect A2A task history"
- related: skills/omni-agents-a2a/SKILL.md, docs/guides/A2A-AGENT-GUIDE.md
- size: 90 lines

### [skills/cli-backup-sync/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-backup-sync/SKILL.md)
**Summary:** CLI command suite for backing up and restoring OmniRoute databases and settings. Covers creating encrypted snapshots, managing automated backup schedules, syncing state with remote cloud storage, and executing archive restores.

**Metadata:**
- tags: skills, cli, backup, restore, sync, cloud-storage, encryption, schedules
- keywords: omniroute backup, backup create, backup restore, backup schedule, backup sync, sync push, sync pull, encrypted backup CLI
- answers: "how do I create an encrypted backup of OmniRoute from the CLI", "how do I schedule automatic database backups", "how do I sync OmniRoute state with cloud storage"
- related: skills/omni-db-backups/SKILL.md, skills/omni-sync-cloud/SKILL.md, docs/ops/BACKUP_AND_RESTORE.md
- size: 227 lines

### [skills/cli-batches/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-batches/SKILL.md)
**Summary:** CLI commands for asynchronous batch inference processing in OmniRoute. Details uploading input JSONL files, creating batch jobs, monitoring execution status, retrieving result datasets, and integrating batch queues into automated CI/CD pipelines.

**Metadata:**
- tags: skills, cli, batches, batch-inference, async-processing, jsonl, ci-cd
- keywords: omniroute batches, batches create, batches list, batches cancel, batches results, batch inference CLI, asynchronous LLM processing
- answers: "how do I submit batch inference jobs using the OmniRoute CLI", "how do I check the progress of batch LLM requests", "how do I download batch processing results"
- related: docs/reference/API_REFERENCE.md, skills/omni-inference/SKILL.md
- size: 113 lines

### [skills/cli-chat/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-chat/SKILL.md)
**Summary:** CLI command reference for executing interactive chat completions directly from the terminal. Explains piping standard input, selecting specific models or auto-combos, streaming token responses in real time, and maintaining multi-turn conversational sessions.

**Metadata:**
- tags: skills, cli, chat, completions, interactive, streaming, terminal
- keywords: omniroute chat, chat stream, chat session, stdin piping, terminal AI chat, interactive completion CLI
- answers: "how do I run an interactive chat session with OmniRoute from the terminal", "how do I pipe files or text into omniroute chat", "how do I stream responses to stdout"
- related: skills/omni-inference/SKILL.md, docs/getting-started/QUICK-START.md
- size: 58 lines

### [skills/cli-compression/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-compression/SKILL.md)
**Summary:** CLI commands for inspecting, configuring, and testing OmniRoute's context compression pipelines. Documents evaluating RTK and Caveman token reduction rules, measuring compression savings across sample prompts, and tuning pipeline aggressiveness.

**Metadata:**
- tags: skills, cli, compression, rtk, caveman, token-reduction, optimization
- keywords: omniroute compression, compression test, compression rules, compression stats, token savings analysis, RTK compression CLI
- answers: "how do I test prompt compression savings from the CLI", "how do I view active compression pipeline statistics", "how do I benchmark RTK vs Caveman on sample inputs"
- related: skills/omni-compression/SKILL.md, docs/compression/COMPRESSION_SYSTEM.md, docs/compression/CAVEMAN.md
- size: 99 lines

### [skills/cli-contexts/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-contexts/SKILL.md)
**Summary:** CLI commands for managing context engineering rules, RTK knowledge bases, and conversation session state. Details inspecting active context pipelines, configuring dynamic context relays, and viewing context engineering analytics.

**Metadata:**
- tags: skills, cli, contexts, context-engineering, rtk, session-state, analytics
- keywords: omniroute context-eng, context-eng analytics, context-eng rules, context-eng inspect, session state CLI, dynamic context injection
- answers: "how do I inspect active context engineering rules from the CLI", "how do I analyze token usage across context layers", "how do I manage conversation session memory"
- related: skills/omni-context-rtk/SKILL.md, docs/compression/CONTEXT_ENGINEERING.md
- size: 249 lines

### [skills/cli-cost-usage/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-cost-usage/SKILL.md)
**Summary:** CLI command suite for tracking API expenditures, token consumption metrics, and budget limits. Covers generating aggregate spend summaries across providers, auditing usage by API key, configuring spending alert thresholds, and exporting usage datasets.

**Metadata:**
- tags: skills, cli, cost-usage, budget, spend-tracking, metrics, token-audit
- keywords: omniroute cost, cost summary, cost export, cost budget, usage logs, spend tracking CLI, token analytics
- answers: "how do I view total API spending and token consumption across providers", "how do I export usage logs from the CLI", "how do I set budget alerts from the command line"
- related: skills/omni-budget/SKILL.md, skills/omni-usage-logs/SKILL.md, docs/ops/PROMETHEUS_METRICS.md
- size: 160 lines

### [skills/cli-eval/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-eval/SKILL.md)
**Summary:** CLI command reference for executing automated model evaluation suites, latency benchmarks, and prompt regression tests. Explains running cross-provider comparisons, evaluating output quality against baselines, and profiling TTFT and token generation speed.

**Metadata:**
- tags: skills, cli, eval, benchmarks, latency, quality-scoring, regression-testing
- keywords: omniroute eval, eval run, eval benchmark, eval compare, model evaluation CLI, latency profiling, cross-provider benchmark
- answers: "how do I run automated model benchmarks from the CLI", "how do I compare response quality and latency between providers", "how do I benchmark prompt templates"
- related: docs/routing/AUTO-COMBO.md, skills/cli-models/SKILL.md
- size: 178 lines

### [skills/cli-health/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-health/SKILL.md)
**Summary:** CLI commands for inspecting OmniRoute server health, provider latency metrics, and circuit breaker trip states. Details pinging upstream endpoints, diagnosing connectivity bottlenecks, and validating daemon readiness.

**Metadata:**
- tags: skills, cli, health, monitoring, circuit-breakers, latency, ping
- keywords: omniroute health, health check, health ping, health providers, server diagnostics CLI, upstream status
- answers: "how do I check the health and status of upstream AI providers from the CLI", "how do I inspect circuit breaker states", "how do I ping the local OmniRoute server"
- related: skills/omni-resilience/SKILL.md, docs/ops/HEALTH_CHECKS.md, docs/ops/PROMETHEUS_METRICS.md
- size: 55 lines

### [skills/cli-keys/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-keys/SKILL.md)
**Summary:** CLI commands for managing OmniRoute client API keys and upstream provider credentials. Covers generating scoped keys, setting rate limits, revoking compromised tokens, and bulk-importing provider credentials from `.env` files.

**Metadata:**
- tags: skills, cli, keys, api-keys, credentials, security, env-import
- keywords: omniroute keys, keys create, keys list, keys revoke, keys import, credential management CLI, scoped tokens
- answers: "how do I create a new API key from the CLI", "how do I import provider API keys from a .env file", "how do I revoke an API key via command line"
- related: skills/omni-api-keys/SKILL.md, docs/security/API_KEY_MANAGEMENT.md, docs/getting-started/PROVIDERS-GUIDE.md
- size: 140 lines

### [skills/cli-mcp/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-mcp/SKILL.md)
**Summary:** CLI command reference for discovering, inspecting, and testing Model Context Protocol (MCP) server tools and resources. Explains listing registered MCP servers, viewing schema signatures, and executing MCP tool calls from the command line.

**Metadata:**
- tags: skills, cli, mcp, model-context-protocol, tools, resources, schemas
- keywords: omniroute mcp, mcp list, mcp call, mcp tools, mcp inspect, MCP CLI testing, Model Context Protocol tools
- answers: "how do I list registered MCP tools using the CLI", "how do I execute an MCP tool call from the terminal", "how do I inspect MCP tool schemas"
- related: skills/omni-mcp/SKILL.md, docs/frameworks/MCP_SERVERS.md, docs/guides/MCP-INTEGRATION-GUIDE.md
- size: 49 lines

### [skills/cli-models/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-models/SKILL.md)
**Summary:** CLI commands for querying OmniRoute's model catalog, checking model capabilities (context window, vision, function calling), inspecting token pricing tiers, and searching models across configured providers.

**Metadata:**
- tags: skills, cli, models, catalog, capabilities, pricing, search
- keywords: omniroute models, models list, models info, models search, model catalog CLI, context length lookup, pricing inspection
- answers: "how do I list available models and their capabilities from the CLI", "how do I check context window limits for a model", "how do I search for vision-capable models"
- related: skills/omni-models/SKILL.md, docs/reference/MODELS_REFERENCE.md, docs/reference/API_REFERENCE.md
- size: 21 lines

### [skills/cli-plugins-skills/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-plugins-skills/SKILL.md)
**Summary:** CLI command reference for managing OmniRoute plugins and agent skill extensions. Details installing external plugins, toggling plugin states, packaging custom extensions, and validating skill schema manifests.

**Metadata:**
- tags: skills, cli, plugins, extensions, custom-skills, packaging, validation
- keywords: omniroute plugins, plugins list, plugins install, plugins build, skills test, plugin manager CLI, extension packaging
- answers: "how do I install and enable OmniRoute plugins from the CLI", "how do I build and package a custom plugin", "how do I validate skill manifests"
- related: skills/cli-skill-collector/SKILL.md, docs/frameworks/LANGFUSE_PLUGIN.md
- size: 245 lines

### [skills/cli-policy-audit/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-policy-audit/SKILL.md)
**Summary:** CLI command suite for auditing security policies, rate-limiting rules, IP access controls, and compliance enforcement. Covers inspecting security audit logs, validating policy rule evaluation, and testing route guard constraints.

**Metadata:**
- tags: skills, cli, policy, audit, security, rate-limits, ip-filtering, compliance
- keywords: omniroute policy, policy check, policy rules, audit logs, security audit CLI, rate limit inspection, Route Guard CLI
- answers: "how do I audit security policies and access logs from the CLI", "how do I inspect active rate limits", "how do I test IP access control rules"
- related: docs/security/SECURITY.md, docs/security/ROUTE_GUARD_TIERS.md, skills/omni-auth/SKILL.md
- size: 158 lines

### [skills/cli-providers/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-providers/SKILL.md)
**Summary:** CLI command reference for managing AI provider configurations. Explains adding new upstream providers, updating API keys and base URLs, enabling or disabling provider endpoints, and running live connection tests.

**Metadata:**
- tags: skills, cli, providers, upstream, credentials, endpoints, connectivity
- keywords: omniroute providers, providers list, providers add, providers test, providers enable, providers disable, provider configuration CLI
- answers: "how do I add a new AI provider from the CLI", "how do I test connectivity to configured providers", "how do I enable or disable specific providers"
- related: skills/omni-providers/SKILL.md, docs/getting-started/PROVIDERS-GUIDE.md, docs/reference/PROVIDER_REFERENCE.md
- size: 227 lines

### [skills/cli-resilience/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-resilience/SKILL.md)
**Summary:** CLI commands for managing fault tolerance and resilience controls. Details viewing circuit breaker metrics, manually tripping or resetting breakers, tuning retry policies, and configuring fallback failover cascades.

**Metadata:**
- tags: skills, cli, resilience, circuit-breakers, failover, retries, fault-tolerance
- keywords: omniroute resilience, resilience status, resilience trip, resilience reset, resilience policy, fault tolerance CLI, circuit breaker management
- answers: "how do I view circuit breaker statuses from the CLI", "how do I manually reset a tripped circuit breaker", "how do I configure retry policies via command line"
- related: skills/omni-resilience/SKILL.md, docs/architecture/RELIABILITY.md, docs/routing/ROUTING_ENGINE.md
- size: 120 lines

### [skills/cli-routing/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-routing/SKILL.md)
**Summary:** CLI commands for configuring and testing request routing behaviors. Documents simulating routing decisions, inspecting auto-combo mode weights (`coding`, `cheap`, `fast`, `smart`), and testing custom route mapping rules.

**Metadata:**
- tags: skills, cli, routing, auto-combo, simulation, weights, load-balancing
- keywords: omniroute routing, routing test, routing rules, routing combo, route simulation CLI, auto-combo weights
- answers: "how do I simulate routing decisions for a specific prompt from the CLI", "how do I inspect auto-combo weights", "how do I configure custom routing rules"
- related: skills/omni-combos-routing/SKILL.md, docs/routing/ROUTING_ENGINE.md, docs/getting-started/AUTO-COMBO-GUIDE.md
- size: 61 lines

### [skills/cli-serve/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-serve/SKILL.md)
**Summary:** Primary CLI entry point for launching and managing the OmniRoute server daemon. Details starting foreground or daemonized server instances, configuring host binding and port overrides, managing graceful shutdowns, and checking server runtime status.

**Metadata:**
- tags: skills, cli, serve, daemon, server-lifecycle, port-binding, background-service
- keywords: omniroute serve, serve start, serve stop, serve status, serve restart, CLI entry point, daemon lifecycle, background process
- answers: "how do I start the OmniRoute server as a background daemon", "how do I configure the host and port for omniroute serve", "how do I stop or restart the running server"
- related: skills/README.md, docs/getting-started/QUICK-START.md, docs/ops/SETUP_GUIDE.md
- size: 225 lines

### [skills/cli-setup/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-setup/SKILL.md)
**Summary:** CLI onboarding and initialization wizard guide. Walks through running initial setup, configuring local SQLite or external databases, generating production JWT secrets, and preparing environment files.

**Metadata:**
- tags: skills, cli, setup, onboarding, wizard, database-init, environment
- keywords: omniroute setup, setup wizard, setup env, setup init, first-time configuration CLI, initialization wizard
- answers: "how do I run the initial OmniRoute setup wizard from the CLI", "how do I initialize the database schema", "how do I generate secrets during CLI onboarding"
- related: docs/getting-started/QUICK-START.md, docs/ops/SETUP_GUIDE.md, docs/ops/ENVIRONMENT.md
- size: 171 lines

### [skills/cli-skill-collector/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-skill-collector/SKILL.md)
**Summary:** CLI command suite for collecting, packaging, and exporting OmniRoute skill definitions into third-party AI coding environments (Claude Desktop, Cursor, Cline, Windsurf). Details manifest generation, validation, and automated directory synchronization.

**Metadata:**
- tags: skills, cli, skill-collector, packaging, export, claude-desktop, cursor, cline
- keywords: omniroute skills, skills collect, skills export, skills sync, skills validate, skill exporter CLI, agent manifest sync
- answers: "how do I export OmniRoute skills to Claude Desktop or Cursor", "how do I synchronize skill manifests across IDEs", "how do I validate custom agent skill schemas"
- related: skills/README.md, skills/cli-plugins-skills/SKILL.md, docs/frameworks/CLAUDE_CODE.md
- size: 279 lines

### [skills/cli-tunnel/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/cli-tunnel/SKILL.md)
**Summary:** CLI commands for establishing and managing secure public tunnels (Cloudflare Tunnels, ngrok, localtunnel) to expose a local OmniRoute instance to external networks with automatic SSL/TLS encryption.

**Metadata:**
- tags: skills, cli, tunnel, cloudflare-tunnel, ngrok, localtunnel, remote-access, ssl
- keywords: omniroute tunnel, tunnel start, tunnel stop, tunnel status, public endpoint CLI, SSL tunnel, secure ingress
- answers: "how do I expose my local OmniRoute server to the internet using a secure tunnel", "how do I start a Cloudflare Tunnel from the CLI", "how do I check tunnel status and URLs"
- related: skills/omni-tunnels/SKILL.md, docs/ops/VM_DEPLOYMENT_GUIDE.md
- size: 65 lines

### [skills/config-codex-cli/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/config-codex-cli/SKILL.md)
**Summary:** Configuration guide and skill manifest for integrating OpenAI Codex CLI with OmniRoute. Explains setting custom base URLs, configuring extended session affinity (`sessionAffinityTtlMs`) for multi-hour coding tasks, and preventing session eviction during agent execution.

**Metadata:**
- tags: skills, codex-cli, openai, session-affinity, agent-workflows, ide-integration
- keywords: OpenAI Codex CLI, sessionAffinityTtlMs, multi-hour sessions, base URL configuration, agent stickiness, Codex integration
- answers: "how do I configure OpenAI Codex CLI to use OmniRoute", "how do I prevent session timeouts during long-running Codex coding tasks", "how does session affinity work with Codex CLI"
- related: docs/frameworks/CODEX_CLI.md, skills/omni-inference/SKILL.md
- size: 37 lines

### [skills/omni-agents-a2a/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-agents-a2a/SKILL.md)
**Summary:** Agent REST skill defining the Agent-to-Agent (A2A) protocol interface. Documents JSON-RPC 2.0 endpoints for dispatching autonomous tasks between AI agents, polling task execution status, streaming step outputs, and exchanging structured payloads.

**Metadata:**
- tags: skills, omni-agent, a2a, agent-to-agent, json-rpc, multi-agent, delegation
- keywords: omni-agents-a2a, /api/a2a/tasks, JSON-RPC 2.0 REST, inter-agent communication, autonomous task dispatch, multi-agent workflows
- answers: "how can an AI agent dispatch tasks to another agent via OmniRoute A2A", "what endpoints handle JSON-RPC agent communication", "how do agents stream task progress"
- related: skills/cli-a2a/SKILL.md, docs/guides/A2A-AGENT-GUIDE.md
- size: 67 lines

### [skills/omni-api-keys/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-api-keys/SKILL.md)
**Summary:** Agent REST skill for programmatic API key administration. Documents endpoints for creating scoped client keys, attaching rate limits and spending quotas, querying key usage analytics, and immediately revoking compromised tokens.

**Metadata:**
- tags: skills, omni-agent, api-keys, rest-api, token-management, rate-limits, quotas
- keywords: omni-api-keys, /api/settings/api-keys, key generation API, scoped permissions, token revocation REST, programmatic key admin
- answers: "how can an AI agent create or revoke API keys via REST", "how are rate limits attached to API keys programmatically", "what API endpoints manage OmniRoute client credentials"
- related: skills/cli-keys/SKILL.md, docs/security/API_KEY_MANAGEMENT.md
- size: 147 lines

### [skills/omni-auth/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-auth/SKILL.md)
**Summary:** Primary authentication and authorization entry point skill for AI agents connecting via REST. Details Bearer token verification, session cookie management, master password authentication, and custom auth header injection across all OmniRoute endpoints.

**Metadata:**
- tags: skills, omni-agent, auth, security, entry-point, bearer-token, session-management
- keywords: omni-auth, REST authentication entry point, Bearer token, /api/auth, session validation, master password, auth headers
- answers: "how does an AI agent authenticate against OmniRoute REST endpoints", "what is the primary entry point skill for REST API access", "how are Bearer tokens validated"
- related: skills/README.md, docs/security/SECURITY.md, docs/reference/API_REFERENCE.md
- size: 121 lines

### [skills/omni-budget/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-budget/SKILL.md)
**Summary:** Agent REST skill for querying and enforcing spending caps and token budgets. Explains monitoring real-time expenditure against hard limits, configuring automated throttling triggers, and retrieving remaining balance metrics.

**Metadata:**
- tags: skills, omni-agent, budget, spend-limits, cost-guard, throttling, balance
- keywords: omni-budget, /api/budget, spending limit API, budget enforcement, automated throttling, token quota management
- answers: "how can an AI agent check current budget limits and spend", "how does OmniRoute enforce spending caps via REST", "how do budget triggers pause inference"
- related: skills/cli-cost-usage/SKILL.md, skills/omni-usage-logs/SKILL.md, docs/ops/PROMETHEUS_METRICS.md
- size: 26 lines

### [skills/omni-cache/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-cache/SKILL.md)
**Summary:** Agent REST skill for managing prompt and semantic response caching layers. Documents inspecting cache hit/miss statistics, configuring semantic similarity thresholds, setting TTL invalidation policies, and purging cached responses.

**Metadata:**
- tags: skills, omni-agent, cache, prompt-cache, semantic-cache, ttl, performance
- keywords: omni-cache, /api/cache, prompt caching REST, semantic cache lookup, cache invalidation, cache hit telemetry
- answers: "how can an AI agent query or purge the response cache", "how is semantic caching configured via API", "what endpoints report cache hit ratios"
- related: docs/architecture/ARCHITECTURE.md, docs/reference/API_REFERENCE.md
- size: 61 lines

### [skills/omni-cli-tools/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-cli-tools/SKILL.md)
**Summary:** Comprehensive agent REST skill (518 lines) exposing OmniRoute CLI execution capabilities via HTTP endpoints. Enables AI agents without direct shell access to run validated CLI subcommands, manage sidecar processes, and query system status through REST bridges.

**Metadata:**
- tags: skills, omni-agent, cli-tools, rest-bridge, command-execution, tool-proxy
- keywords: omni-cli-tools, /api/cli, CLI execution via REST, remote subcommand runner, tool bridge, agent CLI interface
- answers: "how can an AI agent execute OmniRoute CLI commands without terminal access", "how are CLI subcommands proxied over REST", "what security controls govern remote CLI execution"
- related: skills/cli-serve/SKILL.md, skills/omni-version-manager/SKILL.md
- size: 518 lines

### [skills/omni-combos-routing/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-combos-routing/SKILL.md)
**Summary:** Agent REST skill for managing intelligent multi-model combo routing configurations. Details creating and tuning combo definitions, updating dynamic bandit exploration weights, configuring fallback cascade sequences, and querying routing mode metadata (`coding`, `cheap`, `fast`, `smart`).

**Metadata:**
- tags: skills, omni-agent, combos, routing, multi-model, auto-combo, bandit-weights
- keywords: omni-combos-routing, /api/combos, multi-model combos API, routing policy management, fallback cascades, auto-combo tuning
- answers: "how can an AI agent configure multi-model routing combos via REST", "how are auto-combo weights adjusted programmatically", "how do fallback cascades operate via API"
- related: skills/cli-routing/SKILL.md, docs/routing/AUTO-COMBO.md, docs/routing/ROUTING_ENGINE.md
- size: 225 lines

### [skills/omni-compression/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-compression/SKILL.md)
**Summary:** Agent REST skill for managing context compression pipelines. Documents configuring Real-Time Knowledge (RTK) and Caveman compression rules, enabling stacked compression mode, testing token reduction yields, and applying MCP tool definition filtering to achieve 60–90% token savings.

**Metadata:**
- tags: skills, omni-agent, compression, rtk, caveman, token-reduction, mcp-filter
- keywords: omni-compression, /api/compression, context compression REST, RTK rules, Caveman mode, stacked compression, MCP accessibility filter
- answers: "how does an AI agent enable or configure context compression via REST", "how do stacked compression pipelines work", "what endpoints measure token savings"
- related: skills/cli-compression/SKILL.md, docs/compression/COMPRESSION_SYSTEM.md, docs/compression/CAVEMAN.md
- size: 162 lines

### [skills/omni-context-rtk/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-context-rtk/SKILL.md)
**Summary:** Agent REST skill for managing Real-Time Knowledge (RTK) context engineering. Documents injecting dynamic system prompt rules, managing document slicing filters, inspecting active session memory contexts, and tuning context-relay settings.

**Metadata:**
- tags: skills, omni-agent, context-rtk, context-engineering, dynamic-prompts, memory
- keywords: omni-context-rtk, /api/context-eng, RTK context pipeline, dynamic system prompt injection, document slicing, context relay
- answers: "how can an AI agent inject dynamic context into LLM requests", "how are RTK document slices managed via REST", "what endpoints inspect conversation context state"
- related: skills/cli-contexts/SKILL.md, docs/compression/CONTEXT_ENGINEERING.md
- size: 66 lines

### [skills/omni-db-backups/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-db-backups/SKILL.md)
**Summary:** Agent REST skill for triggering and managing database backups programmatically. Details creating point-in-time SQLite/Qdrant snapshots, listing available backup archives, initiating restore operations, and verifying backup file integrity.

**Metadata:**
- tags: skills, omni-agent, db-backups, sqlite, qdrant, snapshots, restore
- keywords: omni-db-backups, /api/backups, database snapshot API, automated backup trigger, restore endpoint, backup verification
- answers: "how can an AI agent trigger a database backup via REST", "how do I list and restore backup archives programmatically", "how is database integrity verified after backup"
- related: skills/cli-backup-sync/SKILL.md, docs/ops/BACKUP_AND_RESTORE.md
- size: 40 lines

### [skills/omni-github-skills/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-github-skills/SKILL.md)
**Summary:** Agent skill manifest for GitHub integration. Outlines repository skill discovery, versioning, and synchronization workflows for pulling agent capabilities directly from remote GitHub repositories.

**Metadata:**
- tags: skills, omni-agent, github, remote-skills, repo-sync, versioning
- keywords: omni-github-skills, GitHub skill integration, remote skill repository, skill sync, automated skill discovery
- answers: "how does OmniRoute discover and sync agent skills from GitHub", "how are remote repository skills versioned"
- related: skills/cli-skill-collector/SKILL.md, skills/cli-plugins-skills/SKILL.md
- size: 13 lines

### [skills/omni-inference/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-inference/SKILL.md)
**Summary:** Exhaustive master inference skill (1161 lines) detailing OmniRoute's complete OpenAI-compatible model execution surface. Covers `/v1/chat/completions`, `/v1/embeddings`, `/v1/models`, audio TTS/STT endpoints, unified web search (`/api/v1/search`), and stateful session leases (`/api/v1/session-leases`) with TTL management and token stickiness.

**Metadata:**
- tags: skills, omni-agent, inference, chat-completions, embeddings, session-leases, search, audio
- keywords: omni-inference, /v1/chat/completions, /v1/embeddings, /v1/models, /api/v1/session-leases, /api/v1/search, audio TTS STT, unified inference API
- answers: "how do AI agents execute chat completions and embeddings via OmniRoute", "how do session leases guarantee model stickiness for multi-turn agents", "how do I use OmniRoute's unified search endpoint"
- related: docs/reference/API_REFERENCE.md, docs/getting-started/QUICK-START.md, skills/omni-models/SKILL.md
- size: 1161 lines

### [skills/omni-mcp/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-mcp/SKILL.md)
**Summary:** Agent REST skill for Model Context Protocol (MCP) server integration. Documents discovering registered MCP tools and resources over REST, querying tool schemas, dispatching dynamic tool executions, and inspecting MCP server connection states.

**Metadata:**
- tags: skills, omni-agent, mcp, model-context-protocol, tool-discovery, tool-execution
- keywords: omni-mcp, /api/mcp, MCP REST bridge, Model Context Protocol server, dynamic tool calling, tool schema discovery
- answers: "how can an AI agent discover and call MCP tools via OmniRoute REST API", "what endpoints manage Model Context Protocol server bridges", "how are MCP tool schemas formatted"
- related: skills/cli-mcp/SKILL.md, docs/frameworks/MCP_SERVERS.md, docs/guides/MCP-INTEGRATION-GUIDE.md
- size: 125 lines

### [skills/omni-models/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-models/SKILL.md)
**Summary:** Agent REST skill for model discovery and capability lookup. Documents querying active models across all upstream providers, inspecting context window limits and token pricing, checking modality support (vision, tools, audio), and mapping model aliases.

**Metadata:**
- tags: skills, omni-agent, models, model-discovery, capabilities, pricing, aliases
- keywords: omni-models, /v1/models, /api/models, model capability lookup, pricing metadata API, model alias mapping
- answers: "how can an AI agent list available models and their capabilities via REST", "how do I check if a model supports vision or function calling", "how is model pricing queried"
- related: skills/cli-models/SKILL.md, docs/reference/MODELS_REFERENCE.md, skills/omni-inference/SKILL.md
- size: 67 lines

### [skills/omni-providers/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-providers/SKILL.md)
**Summary:** Comprehensive agent REST skill (572 lines) for provider catalog administration. Covers configuring upstream AI providers, registering custom OpenAI-compatible endpoints, managing API keys and OAuth tokens, executing latency connection tests, and toggling provider states.

**Metadata:**
- tags: skills, omni-agent, providers, upstream, catalog, connection-testing, credentials
- keywords: omni-providers, /api/settings/providers, provider administration API, custom endpoints, credential management REST, upstream health testing
- answers: "how can an AI agent add or configure an AI provider via REST", "how are custom OpenAI-compatible endpoints registered programmatically", "how do I test provider connectivity via API"
- related: skills/cli-providers/SKILL.md, docs/getting-started/PROVIDERS-GUIDE.md, docs/reference/PROVIDER_REFERENCE.md
- size: 572 lines

### [skills/omni-proxies/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-proxies/SKILL.md)
**Summary:** Agent REST skill manifest for outbound network proxy management. Documents configuring SOCKS5 and HTTP upstream forward proxies, managing egress routes for geo-restricted providers, and inspecting proxy latency.

**Metadata:**
- tags: skills, omni-agent, proxies, network, socks5, http-proxy, egress, routing
- keywords: omni-proxies, /api/proxies, upstream forward proxy, SOCKS5 egress, network routing REST, geo-unblock proxy
- answers: "how does OmniRoute route outbound provider traffic through HTTP/SOCKS5 proxies", "how are proxy endpoints configured via REST"
- related: docs/reference/API_REFERENCE.md, docs/ops/VM_DEPLOYMENT_GUIDE.md
- size: 13 lines

### [skills/omni-resilience/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-resilience/SKILL.md)
**Summary:** Agent REST skill for managing system resilience and fault tolerance. Details querying circuit breaker trip states, latency percentiles (p50/p95/p99), budget protection guards, error rate thresholds, and MCP tool execution audit logs.

**Metadata:**
- tags: skills, omni-agent, resilience, circuit-breakers, latency-sla, fault-tolerance, audit-logs
- keywords: omni-resilience, /api/resilience, circuit breaker API, p50 p95 p99 latency, budget guard, resilience metrics REST
- answers: "how can an AI agent query circuit breaker and latency metrics via REST", "how are fault tolerance thresholds adjusted programmatically", "what endpoints report upstream SLA compliance"
- related: skills/cli-resilience/SKILL.md, docs/architecture/RELIABILITY.md, docs/ops/PROMETHEUS_METRICS.md
- size: 113 lines

### [skills/omni-settings/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-settings/SKILL.md)
**Summary:** Deep system configuration skill (964 lines) covering OmniRoute core settings. Documents configuring extended memory settings, Qdrant vector database parameters, IP access filter allowlists/denylists, default system prompts, and global routing preferences.

**Metadata:**
- tags: skills, omni-agent, settings, configuration, qdrant, vector-db, memory, ip-filtering
- keywords: omni-settings, /api/settings, system configuration REST, Qdrant vector config, extended memory, IP filtering API, global defaults
- answers: "how can an AI agent update OmniRoute system settings via REST", "how is Qdrant vector database integration configured", "how are IP allowlists and memory settings updated programmatically"
- related: docs/architecture/ARCHITECTURE.md, docs/ops/ENVIRONMENT.md, docs/security/SECURITY.md
- size: 964 lines

### [skills/omni-sync-cloud/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-sync-cloud/SKILL.md)
**Summary:** Agent REST skill for cloud synchronization. Covers pushing and pulling configuration bundles across distributed OmniRoute instances, syncing provider credentials with remote cloud backends, and checking cluster synchronization status.

**Metadata:**
- tags: skills, omni-agent, sync-cloud, multi-instance, config-sync, cloud-storage, cluster
- keywords: omni-sync-cloud, /api/sync, cloud configuration sync, multi-instance replication, cluster state synchronization
- answers: "how do distributed OmniRoute instances sync configuration via REST", "how do I push local settings to cloud storage programmatically", "what endpoints report sync status"
- related: skills/cli-backup-sync/SKILL.md, docs/ops/BACKUP_AND_RESTORE.md
- size: 94 lines

### [skills/omni-tunnels/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-tunnels/SKILL.md)
**Summary:** Agent REST skill manifest for public ingress tunnel management. Documents initializing and stopping Cloudflare and ngrok tunnels via API, retrieving live public URLs, and managing secure SSL ingress.

**Metadata:**
- tags: skills, omni-agent, tunnels, ingress, cloudflare, ngrok, remote-access
- keywords: omni-tunnels, /api/tunnels, tunnel management API, remote access endpoints, public ingress REST
- answers: "how can an AI agent start or stop public ingress tunnels via REST", "how are tunnel URLs retrieved programmatically"
- related: skills/cli-tunnel/SKILL.md, docs/ops/VM_DEPLOYMENT_GUIDE.md
- size: 13 lines

### [skills/omni-usage-logs/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-usage-logs/SKILL.md)
**Summary:** Agent REST skill for auditing request execution logs and token metrics. Details querying filtered request history, analyzing token throughput and cost breakdowns per model/provider, and exporting audit trails in JSON/CSV formats.

**Metadata:**
- tags: skills, omni-agent, usage-logs, audit, token-metrics, request-logs, export
- keywords: omni-usage-logs, /api/stats/logs, usage logs API, request audit trail, token consumption analytics, CSV export REST
- answers: "how can an AI agent query past request logs and token usage via REST", "how do I filter usage logs by provider or status code", "how are audit logs exported programmatically"
- related: skills/cli-cost-usage/SKILL.md, docs/ops/PROMETHEUS_METRICS.md, docs/reference/API_REFERENCE.md
- size: 220 lines

### [skills/omni-version-manager/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-version-manager/SKILL.md)
**Summary:** In-depth daemon lifecycle skill (454 lines) governing OmniRoute sidecars and companion services (9Router, CLIProxyAPI). Documents health verification over loopback endpoints, managing process restarts, checking compatibility versions, and inspecting sidecar IPC status.

**Metadata:**
- tags: skills, omni-agent, version-manager, sidecars, 9router, cliproxyapi, daemon-lifecycle, ipc
- keywords: omni-version-manager, /api/version, sidecar daemon manager, 9Router, CLIProxyAPI, loopback management, process lifecycle REST
- answers: "how does OmniRoute manage companion sidecar processes (9Router, CLIProxyAPI)", "how are sidecar versions and health verified over loopback", "how do AI agents trigger daemon restarts"
- related: docs/architecture/ARCHITECTURE.md, skills/omni-cli-tools/SKILL.md
- size: 454 lines

### [skills/omni-webhooks/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/omni-webhooks/SKILL.md)
**Summary:** Agent REST skill for webhook event subscriptions and dispatch management. Details registering HTTP callback URLs for provider outage alerts, budget threshold breaches, and failover notifications, with signature verification and retry delivery logs.

**Metadata:**
- tags: skills, omni-agent, webhooks, event-notifications, alerts, failover-events, callbacks
- keywords: omni-webhooks, /api/webhooks, webhook subscription API, event alerts REST, provider outage notification, budget breach webhooks
- answers: "how do AI agents subscribe to OmniRoute webhook alerts", "what events trigger webhook notifications", "how are webhook payloads and HMAC signatures verified"
- related: docs/reference/API_REFERENCE.md, docs/architecture/RELIABILITY.md
- size: 68 lines

### [skills/ponytail/SKILL.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/skills/ponytail/SKILL.md)
**Summary:** Agent coding skill definition implementing strict YAGNI (You Aren't Gonna Need It) and minimalist implementation principles. Instructs AI coding agents to produce the absolute smallest working code change, reject speculative abstraction, and favor immediate pragmatic fixes over architectural refactoring.

**Metadata:**
- tags: skills, ponytail, yagni, minimalist-coding, agent-rules, coding-standards
- keywords: ponytail skill, YAGNI coding, minimalist agent, anti-overengineering, pragmatic code changes, simplicity enforcement
- answers: "what is the ponytail agent skill and how does it enforce minimalist coding", "how can an AI agent avoid over-engineering solutions", "what rules guide lazy/minimal implementation in OmniRoute"
- related: skills/README.md, docs/frameworks/CLAUDE_CODE.md
- size: 102 lines

## Plans

### [11690-anysearch-provider-integration.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/plans/11690-anysearch-provider-integration.md)
**Summary:** Implementation plan for integrating the AnySearch search and extract provider across 10 architectural layers (registry, handlers, dispatch maps, MCP schemas, validation, docs, and test suites). Documents the `fallbackOnly` routing posture to prevent cost-0 domination, keyless vs. Bearer auth semantics (1000 requests/day free tier), and deliberate exclusions from auto-routing.

**Metadata:**
- tags: plans, search-providers, anysearch, web-fetch, integration, pr-11690
- keywords: AnySearch, webSearch, webFetch, extract API, fallbackOnly, searchRegistry, searchProxy, xquik template, searchTools, anonymous extract
- answers: "how is AnySearch integrated as a search provider", "what architectural layers are touched when adding a new search provider", "what are the rate limits and auth rules for AnySearch", "why is AnySearch configured as fallbackOnly"
- related: PROVIDER_REFERENCE.md, SEARCH_TOOLS_STUDIO.md, MCP-SERVER.md
- size: 46 lines

### [7778-hierarchical-admission.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/plans/7778-hierarchical-admission.md)
**Summary:** Step-by-step engineering plan for issue #7778 to transition from account-only concurrency control to atomic multi-key hierarchical admission (global, provider, and account levels). Outlines the in-place generalization of account semaphores to `acquireMany()`, stream-retained releases, and updates to the resilience settings pipeline.

**Metadata:**
- tags: plans, admission-control, concurrency, resilience, semaphores, issue-7778
- keywords: hierarchical admission, semaphore, acquireMany, atomic reservation, concurrency gates, chatCore, Bottleneck, rate limiting, connection pooling
- answers: "how does hierarchical admission control work across global and provider levels", "how are multi-key semaphores acquired and released in chatCore", "how does account rotation affect concurrency limits"
- related: admission-lanes.md, RESILIENCE_GUIDE.md, ARCHITECTURE.md
- size: 24 lines

## Repo meta / contributing / misc

- **[AGENTS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/AGENTS.md)** (748 lines) — Single source of truth for all AI assistants: project architecture, conventions, the 23 Hard Rules, testing/quality gates, git workflow, PII handling. Claude Code and GEMINI.md only add assistant-specific deltas pointing back here.

  **Metadata:** tags: repo-meta, agents, hard-rules, conventions, architecture, testing, git-workflow
  keywords: single source of truth, 23 Hard Rules, worktree isolation, PII handling, quality gates, contribution workflow, subagent rules, git stash ban
  answers: "what are the hard rules for agents in OmniRoute", "where do I find project conventions for AI assistants", "what is the worktree isolation protocol", "how do I contribute to OmniRoute"
  related: CLAUDE.md, GEMINI.md, CONTRIBUTING.md
  size: 748 lines

- **[CLAUDE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/CLAUDE.md)** (70 lines) — Claude Code-specific operational overrides: worktree isolation protocol, cross-session safety (git stash ban, PR verification), and path overrides for superpowers/planning artifacts (redirects docs/superpowers to _tasks/).

  **Metadata:** tags: repo-meta, claude-code, worktree, safety, planning-artifacts
  keywords: CLAUDE.md, worktree isolation, git stash ban, PR verification, hard rules, superpowers paths, _tasks directory
  answers: "what does CLAUDE.md do in OmniRoute", "how does Claude Code worktree isolation work", "where should superpowers planning artifacts be saved"
  related: AGENTS.md, CONTRIBUTING.md
  size: 70 lines

- **[GEMINI.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/GEMINI.md)** — Gemini-specific rules: points all project rules to AGENTS.md, notes skill activation via `activate_skill` tool. No Gemini-only rules exist beyond this pointer.

  **Metadata:** tags: repo-meta, gemini, agents-pointer
  keywords: GEMINI.md, AGENTS.md, activate_skill, single source of truth
  answers: "are there Gemini-specific rules in OmniRoute", "does GEMINI.md have its own project rules"
  related: AGENTS.md, CLAUDE.md
  size: ~14 lines

- **[CODE_OF_CONDUCT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/CODE_OF_CONDUCT.md)** — Contributor Covenant Code of Conduct.

  **Metadata:** tags: repo-meta, conduct, contributing
  keywords: contributor covenant, code of conduct, community guidelines
  answers: "what is the OmniRoute code of conduct"
  related: CONTRIBUTING.md
  size: 131 lines

- **[CONTRIBUTING.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/CONTRIBUTING.md)** (415 lines) — Full contribution guide: dev setup (Node 22/24, npm), environment variables, clone/install steps, and pointer to the Contribution Golden Path for per-change workflow.

  **Metadata:** tags: repo-meta, contributing, setup, golden-path
  keywords: contribution guide, dev setup, Node.js, npm install, env variables, contribution golden path, docs/ops/CONTRIBUTION_GOLDEN_PATH.md
  answers: "how do I contribute to OmniRoute", "what are the dev setup prerequisites", "where is the contribution golden path"
  related: AGENTS.md, CLAUDE.md, docs/ops/CONTRIBUTION_GOLDEN_PATH.md
  size: 415 lines

- **[README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/README.md)** (1672 lines) — Main project README: hero banner, ~1.47B free tokens/month headline with pool-dedup methodology, feature highlights (356 providers, 150+ free tiers, 19 routing strategies, RTK+Caveman compression), star badge, community links.

  **Metadata:** tags: repo-meta, readme, project-overview, free-tier, badges
  keywords: hero banner, free tokens methodology, pool dedup, 356 providers, 150+ free tiers, RTK Caveman compression, star badge, Discord, LinkedIn
  answers: "what is OmniRoute", "how many free tokens does OmniRoute provide", "what are OmniRoute's key features", "how is the free token headline computed"
  related: docs/README.md, ROADMAP.md, FREE_TIERS.md
  size: 1672 lines

- **[ROADMAP.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/ROADMAP.md)** — Version-gated roadmap: 3.8.x preparation rail (3.8.50→3.8.54), validation rail (3.8.55→3.8.59), LTS anchor (3.9.0), modular 4.0. Quality gates per version, feature-freeze announcements.

  **Metadata:** tags: repo-meta, roadmap, versioning, releases, planning
  keywords: version-gated, 3.8.x rail, 3.9.0 LTS, 4.0 modular, quality gates, release channels, merge queue, canary
  answers: "what is OmniRoute's release roadmap", "what versions are planned", "what does v3.8.x focus on", "when is v4.0"
  related: CHANGELOG.md, README.md
  size: ~59 lines

- **[SECURITY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/SECURITY.md)** — Security policy: vulnerability reporting via GitHub Security Advisories (not public issues), response timeline (48h ack, 5d triage, 14d patch for critical), supported versions table, security architecture diagram (CORS → Authz pipeline → Guardrails → Rate Limiter → Circuit Breaker).

  **Metadata:** tags: repo-meta, security, vulnerabilities, authz, hardening
  keywords: security policy, GitHub Security Advisories, response timeline, authz pipeline, guardrails, rate limiter, circuit breaker, model lockout, route guard tiers, manage-scope MCP
  answers: "how do I report a security vulnerability", "what is OmniRoute's security architecture", "what are the route guard tiers", "how long for security patch response"
  related: docs/security/, MANAGEMENT-AUTH.md, ROUTE_GUARD_TIERS.md
  size: ~50 lines

- **[THIRD_PARTY_NOTICES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/THIRD_PARTY_NOTICES.md)** — Third-party license notices: wreq-js native transport (npm SLSA attestations), codex-chatgpt-web, and other dependencies.

  **Metadata:** tags: repo-meta, licenses, third-party, legal
  keywords: third-party notices, wreq-js, SLSA attestations, licenses, codex-chatgpt-web
  answers: "what third-party libraries does OmniRoute use", "where are the license notices"
  related: README.md, package.json
  size: ~95 lines

- **[CHANGELOG.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/CHANGELOG.md)** (13727 lines) — Full changelog: unreleased features and fixes organized by category (dashboard, SSE, proxy, providers, CLI, routing, compression). Search/grep for a version rather than reading wholesale.

  **Metadata:** tags: repo-meta, changelog, releases, history
  keywords: changelog, unreleased, features, fixes, version history, proxy-health sweep, egress-IP sharing, cursor-api provider, adaptive context-budget
  answers: "what changed in OmniRoute recently", "what's new in v3.8.x", "how do I find changes for a specific version", "what features are unreleased"
  related: ROADMAP.md, README.md
  size: 13727 lines

- **[.github/copilot-instructions.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/.github/copilot-instructions.md)** — PR/coverage requirements for Copilot-assisted PRs: 60% coverage gate for statements/lines/functions/branches, test-with-fix workflow, smallest test layer guidance (unit→integration→e2e).

  **Metadata:** tags: repo-meta, copilot, pr-guidelines, testing, coverage
  keywords: PR instructions, coverage gate, 60%, npm run test:coverage, unit tests, integration tests, e2e, automated tests in PR
  answers: "what are the PR coverage requirements", "how does copilot handle OmniRoute PRs", "what test layer should I use"
  related: .github/pull_request_template.md, AGENTS.md
  size: 16 lines

- **[.github/pull_request_template.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/.github/pull_request_template.md)** — PR template: change type, validation checkboxes (unit suite, lint, golden path checks), coverage notes, reviewer notes. Links to Contribution Golden Path.

  **Metadata:** tags: repo-meta, pr-template, contributing, validation
  keywords: PR template, change type, validation checklist, golden path, coverage notes, reviewer notes, SonarQube opt-in
  answers: "what goes in an OmniRoute PR", "what is the PR template checklist", "how do I document PR validation"
  related: .github/copilot-instructions.md, CONTRIBUTING.md
  size: 35 lines

- **[docs/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/README.md)** — Docs folder's own navigable index grouped by intent (non-tech users, guides, architecture, providers, routing, compression, frameworks, security, reference, ops, skills, plans). Points to root README/ROADMAP/CHANGELOG.

  **Metadata:** tags: repo-meta, docs-index, navigation, overview
  keywords: docs index, navigable, topic groups, quick start, getting started, guides, architecture, providers, routing, compression, frameworks, security, reference, ops, skills, plans
  answers: "where is the docs index", "how is OmniRoute documentation organized", "which doc covers what topic"
  related: omniroute-index-prompt.md, README.md
  size: ~50 lines

- **[docs/DEVELOPER-ENVIRONMENT.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/DEVELOPER-ENVIRONMENT.md)** — Dev environment notes: .env postinstall behavior, local workflow, scanner notes for embedded WASM, incident response for leaked secrets.

  **Metadata:** tags: repo-meta, dev-environment, env, security
  keywords: .env file, postinstall, local development, secret scanning, WASM blobs, incident response, git filter-repo
  answers: "how does OmniRoute handle .env files", "what if a secret is committed", "how to handle scanner false positives"
  related: CONTRIBUTING.md, SECURITY.md
  size: ~30 lines

- **[docs/DEVIN_CLAUDE_BRIDGE.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/DEVIN_CLAUDE_BRIDGE.md)** — Devin↔Claude bridge: pinned Claude Code version (2.1.258), offline mock + live three-scenario validation, isolation proof (topology, mounts, non-root, no Docker socket, no Anthropic env vars), ACP stdio integration.

  **Metadata:** tags: repo-meta, devin, claude-bridge, isolation, acp, validation
  keywords: devin-cli-agentic, Claude Code pin, isolation proof, ACP stdio, MCP stdio, offline mock, live validation, Anthropic isolation
  answers: "how does the Devin Claude bridge work", "what Claude Code version is pinned", "how is isolation verified", "what does the isolation proof check"
  related: docs/DEVIN_CLAUDE_BRIDGE.md, AGENTS.md
  size: ~77 lines

- **[docs/diagrams/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/diagrams/README.md)** — Diagrams folder: Mermaid sources (.mmd) and exported SVGs for v3.8.0 architecture flows, plus hand-authored SMIL animated SVGs (tier-cascade, pool-fair-share, combo-always-on, etc.). Render command: `npm run docs:render-diagrams`.

  **Metadata:** tags: repo-meta, diagrams, mermaid, svgs, architecture
  keywords: diagram sources, exported SVGs, mermaid, SMIL animation, request-pipeline, auto-combo-scoring, resilience-3layers, i18n-flow, MCP-tools, cloud-agent-flow, authz-pipeline, db-schema
  answers: "what diagrams exist in OmniRoute", "how are diagrams rendered", "where are the architecture diagrams stored"
  related: docs/architecture/, README.md
  size: ~54 lines

- **[docs/assets/flags/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/assets/flags/README.md)** — Flag icon assets: SVG country flags from lipis/flag-icons (MIT), served locally instead of Unicode emoji for Windows/Safari compatibility in the language selector. Six Indian-language cells reuse in.svg.

  **Metadata:** tags: repo-meta, flags, assets, i18n, svg
  keywords: flag icons, lipis/flag-icons, MIT license, country flags, language selector, Windows rendering, Safari WebKit, ISO 3166-1 alpha-2
  answers: "why does OmniRoute use SVG flags instead of emoji", "where do the flag icons come from", "how are flags organized"
  related: README.md, docs/i18n/
  size: ~26 lines

- **[docs/comparison/OMNIROUTE_VS_ALTERNATIVES.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/comparison/OMNIROUTE_VS_ALTERNATIVES.md)** — Objective feature comparison vs LiteLLM, OpenRouter, Portkey: providers count (329 vs ~100/~50/~30), architecture (self-hosted vs SaaS), pricing, deployment, protocol support. Methodology: public repos audited 2026-Q2.

  **Metadata:** tags: repo-meta, comparison, alternatives, liteLLM, openrouter, portkey
  keywords: OmniRoute vs alternatives, feature comparison, self-hosted, SaaS, providers count, pricing, deployment, protocol support, 2026-Q2 audit
  answers: "how does OmniRoute compare to LiteLLM", "what are alternatives to OmniRoute", "OmniRoute vs OpenRouter vs Portkey", "is OmniRoute self-hosted"
  related: README.md, docs/reference/
  size: ~70 lines

- **[docs/OMNIROUTE_ALLOCATION_HANDOFF.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/OMNIROUTE_ALLOCATION_HANDOFF.md)** — Allocation vs quota distinction: allocation is governance limits set by admin; quota is external provider capacity. `ensurePool` is idempotent. Status endpoint `GET /api/omniroute/status`, verification via `npm run omniroute:verify`.

  **Metadata:** tags: repo-meta, allocation, quota, ensurePool, status
  keywords: allocation vs quota, ensurePool idempotent, GET /api/omniroute/status, npm run omniroute:verify, Ghostlight budgets, pool policies
  answers: "what is the difference between allocation and quota", "how does ensurePool work", "how to verify OmniRoute status"
  related: docs/OMNIROUTE_PROVIDER_FAILOVER.md, docs/OMNIROUTE_QUOTA_TELEMETRY.md, docs/OMNIROUTE_ROUTING_POLICY.md
  size: 10 lines

- **[docs/OMNIROUTE_PROVIDER_FAILOVER.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/OMNIROUTE_PROVIDER_FAILOVER.md)** — Failover classification: transient failures (timeouts, network, rate limits, 5xx) may fail over; auth, permission, invalid requests, unavailable models, unknown failures are not retried blindly. Default: 3 provider attempts, rate-limit retry, admin disablement separate from circuit state.

  **Metadata:** tags: repo-meta, failover, retry, circuit-breaker, resilience
  keywords: failover classification, transient failures, circuit states closed/open/half-open, cooldown probe, rate limit retry, admin disablement
  answers: "how does OmniRoute handle provider failover", "what failures trigger retry", "what are circuit states", "how is failover classified"
  related: docs/OMNIROUTE_ALLOCATION_HANDOFF.md, docs/OMNIROUTE_QUOTA_TELEMETRY.md, docs/OMNIROUTE_ROUTING_POLICY.md
  size: 9 lines

- **[docs/OMNIROUTE_QUOTA_TELEMETRY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/OMNIROUTE_QUOTA_TELEMETRY.md)** — Quota telemetry states: healthy, approaching_limit, exhausted, unavailable, unknown. Truthful states: unavailable ≠ exhausted, unknown ≠ disabled. Source preference order: official API → authenticated usage API → response headers → admin config → local estimates.

  **Metadata:** tags: repo-meta, quota, telemetry, states, source-priority
  keywords: quota telemetry, healthy/approaching_limit/exhausted/unavailable/unknown, source preference order, local estimates not billing data, response header mapping
  answers: "what are quota telemetry states", "how does OmniRoute determine quota health", "what is the source priority for quota data"
  related: docs/OMNIROUTE_ALLOCATION_HANDOFF.md, docs/OMNIROUTE_PROVIDER_FAILOVER.md, docs/OMNIROUTE_ROUTING_POLICY.md
  size: 17 lines

- **[docs/OMNIROUTE_ROUTING_POLICY.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/docs/OMNIROUTE_ROUTING_POLICY.md)** — Routing policy: preserves capability/combo selection, applies allocation, health, circuit, quota, latency, reliability, model preference, cost factors. Adaptive score is explainable (selected + ranked candidates). Route preview endpoint `POST /api/omniroute/route/preview` is deterministic, zero upstream requests.

  **Metadata:** tags: repo-meta, routing-policy, scoring, preview, explainable
  keywords: routing policy, adaptive score, explainable, route preview, POST /api/omniroute/route/preview, liveRequestExecuted false, exhausted quota ineligible, unknown quota neutral
  answers: "how does OmniRoute routing policy work", "what factors affect routing decisions", "how does route preview work", "is the routing score explainable"
  related: docs/OMNIROUTE_ALLOCATION_HANDOFF.md, docs/OMNIROUTE_PROVIDER_FAILOVER.md, docs/OMNIROUTE_QUOTA_TELEMETRY.md
  size: 10 lines

- **[bin/cli/CONVENTIONS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/bin/cli/CONVENTIONS.md)** — Normative CLI conventions: git-style nested verbs (`omniroute keys add`), flags (--long/-s, kebab-case, --no-foo), output formats (table/json/jsonl/csv via `emit()`). Every new CLI command must follow this.

  **Metadata:** tags: repo-meta, cli, conventions, normative, subcommands
  keywords: CLI conventions, subcommand style, git-style verbs, flags, --long, -s shorthand, kebab-case, --no-foo, output formats, table/json/jsonl/csv, emit()
  answers: "what are the CLI naming conventions", "how do CLI subcommands work", "what output formats does the CLI support", "how are flags named"
  related: bin/cli/README.md, docs/guides/CLI-INTEGRATIONS.md
  size: 224 lines

- **[bin/cli/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/bin/cli/README.md)** — CLI internals overview: runtime structure, helpers, commands for the `omniroute` binary. Points to CONVENTIONS.md as the normative reference.

  **Metadata:** tags: repo-meta, cli, internals, overview
  keywords: bin/cli, CLI runtime, program.mjs Commander, apiFetch, helpers, omniroute binary, output.mjs
  answers: "what is in the bin/cli directory", "how is the CLI structured", "where is the CLI entry point"
  related: bin/cli/CONVENTIONS.md, AGENTS.md
  size: 146 lines

- **[open-sse/mcp-server/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/open-sse/mcp-server/README.md)** (689 lines) — MCP Server exposing OmniRoute gateway intelligence as 110 tools for AI agents (Claude Desktop, Cursor, VS Code Copilot). Architecture diagram: Agent → MCP Protocol → 107 MCP Tools + Scope Enforcement + Audit Logger → OmniRoute Gateway (port 20128).

  **Metadata:** tags: repo-meta, mcp-server, open-sse, tools, agent-integration
  keywords: MCP server, 110 tools, 107 MCP tools, scope enforcement, audit logger SHA-256 SQLite, Claude Desktop, Cursor, VS Code Copilot, port 20128, quick start env vars
  answers: "what does the OmniRoute MCP server do", "how many MCP tools are available", "how do I connect Claude Desktop to OmniRoute", "what is the MCP server architecture"
  related: docs/frameworks/MCP-SERVER.md, AGENTS.md
  size: 689 lines

- **[open-sse/services/AGENTS.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/open-sse/services/AGENTS.md)** — open-sse/services routing engine & cross-cutting services (134 modules): combo routing engine (combo.ts handleComboChat/resolveComboTargets), rate limiting, quota, token refresh, fallback, circuit breaker, IP filter, signature cache, volume detector.

  **Metadata:** tags: repo-meta, open-sse, services, routing-engine, architecture
  keywords: open-sse/services, 134 service modules, combo.ts, handleComboChat, resolveComboTargets, rate limiting, quota management, token refresh, fallback, circuit breaker, ipFilter, signatureCache, volumeDetector
  answers: "what services are in open-sse", "how does the combo routing engine work", "what are the 134 service modules", "where is the routing engine"
  related: docs/architecture/, AGENTS.md
  size: 50 lines

- **[examples/plugins/langfuse/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/examples/plugins/langfuse/README.md)** — Langfuse plugin: emits generation traces for every LLM completion routed through OmniRoute. Records prompt, response, model, provider, token usage, latency, error details to Langfuse cloud or self-hosted. Install via plugins path or marketplace UI.

  **Metadata:** tags: repo-meta, langfuse, plugin, tracing, observability
  keywords: Langfuse, generation traces, LLM completions, plugin, observability, tracing, marketplace, npm install langfuse
  answers: "how does the Langfuse plugin work", "how to install the Langfuse plugin", "what data does the Langfuse plugin record", "where to put the Langfuse plugin"
  related: docs/frameworks/, AGENTS.md
  size: ~45 lines

- **[examples/quickstart/README.md](vscode://file/C:/Dev/Servers/OmniRoute/repo/examples/quickstart/README.md)** — Quickstart code examples: copy-paste scripts for first response in under a minute. Python (requests), Node.js (axios), Bash/cURL, PHP (cURL). All use `auto` model with dummy Bearer key.

  **Metadata:** tags: repo-meta, quickstart, examples, python, nodejs, curl, php
  keywords: quickstart, code examples, python requests, nodejs axios, curl terminal, php curl, auto model, dummy key, localhost:20128/v1
  answers: "how do I make my first OmniRoute call", "what quickstart examples exist", "how to use auto model in code", "what languages are supported in examples"
  related: docs/guides/SETUP_GUIDE.md, README.md
  size: ~44 lines

---

## Usage
Ask me things like "where's compression rule syntax documented" or "how does auto-combo scoring work" — I'll check this index, open the 1-3 relevant files, and answer from the actual content (not from this summary). This file is a map only; some entries (especially Architecture/Reference/Security, which I haven't read in full yet) are titled from headings/context rather than full-content review — flag me if one looks off and I'll verify against the source.
