# OmniRoute Documentation Index (GitHub links)

Purpose: fast lookup for "which doc covers X" without re-scanning the whole repo.
Source of truth is always the linked file — this index is a map, not a replacement.
214 files indexed (excludes docs\i18n, docs\changelog). Generated 2026-09-05.
Links point to the public GitHub repo: [diegosouzapw/OmniRoute](https://github.com/diegosouzapw/OmniRoute) (branch: `main`).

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
- **[README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/README.md)** - Omniroute Github project README Introduction
- **[QUICK-START.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/getting-started/QUICK-START.md)** — Install (npm/Docker/source) → start → connect a free provider → verify → point an IDE/CLI (VSCode Continue.dev, Codex CLI) at OmniRoute. The fastest "get running" doc.
- **[PROVIDERS-GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/getting-started/PROVIDERS-GUIDE.md)** — Provider types (Free/API-key/OAuth/Web-Cookie), step-by-step connect flow, best free vs. best paid provider tables, local MLX (Apple Silicon) setup, provider-specific key links.
- **[AUTO-COMBO-GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/getting-started/AUTO-COMBO-GUIDE.md)** — What `model: "auto"` does, the 6 variants (`auto/coding`, `/fast`, `/cheap`, `/smart`, `/offline`), the scoring factors and weights, failure/self-healing layers, bandit exploration. Links to routing/AUTO-COMBO.md for the technical deep-dive.
- **[FREE-TIERS-GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/getting-started/FREE-TIERS-GUIDE.md)** — What "free tier" means per provider (keyless/uncapped, signup grant, limited), table of representative free providers with quotas, how to stack multiple for fallback coverage, current audited totals (~1.51B tokens/month recurring). Links to reference/FREE_TIERS.md for the full catalog.
- **[WEB-COOKIE-GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/getting-started/WEB-COOKIE-GUIDE.md)** — How Web Cookie providers work (browser-session auth, not API key), critical warning to copy cookies from a live Network request not cookie storage, what's supported/not supported (no tool calling), troubleshooting.

## Guides
User/operator-facing how-tos, generally longer and more detailed than Getting Started.

- **[ANTIGRAVITY-ONBOARDING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/ANTIGRAVITY-ONBOARDING.md)** — Onboarding flow for the Antigravity (Google One AI) provider.
- **[CLAUDE-CODE-CONFIGURATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/CLAUDE-CODE-CONFIGURATION.md)** — Configuring the Claude Code CLI to route through OmniRoute.
- **[CLI-INTEGRATIONS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/CLI-INTEGRATIONS.md)** — Generic `omniroute run <target>` launcher covering claude, codex, aider, goose, opencode, qwen, gemini CLIs.
- **[CODEX-APP-SERVER-PROVIDER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/CODEX-APP-SERVER-PROVIDER.md)** — The `codex-app-server` provider (OpenAI Codex via app-server protocol).
- **[CODEX-CLI-CONFIGURATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/CODEX-CLI-CONFIGURATION.md)** — Configuring OpenAI Codex CLI with OmniRoute.
- **[COST_TRACKING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/COST_TRACKING.md)** — How cost/spend tracking works across providers.
- **[DOCKER_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/DOCKER_GUIDE.md)** — Full Docker deployment guide, incl. image tags/release channels (`:latest` vs pinned SemVer).
- **[ELECTRON_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/ELECTRON_GUIDE.md)** — Desktop (Electron) app usage guide.
- **[FEATURES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/FEATURES.md)** — Gallery/overview of dashboard features.
- **[FREE_PROVIDER_RANKINGS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/FREE_PROVIDER_RANKINGS.md)** — Arena-ELO-based quality rankings of free providers.
- **[I18N.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/I18N.md)** — Internationalization: adding/maintaining translations.
- **[KIRO_SETUP.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/KIRO_SETUP.md)** — Setup steps specific to the Kiro AI free provider.
- **[MANAGEMENT-AUTH.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/MANAGEMENT-AUTH.md)** — Authentication for the management/dashboard interface.
- **[PWA_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/PWA_GUIDE.md)** — Progressive Web App install/usage.
- **[REMOTE-MODE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/REMOTE-MODE.md)** — Running OmniRoute in remote mode (accessing it from another machine).
- **[SETUP_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/SETUP_GUIDE.md)** — Full setup guide (broader than Quick Start).
- **[TERMUX_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/TERMUX_GUIDE.md)** — Headless setup on Android/Termux.
- **[THINKING_BUDGET.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/THINKING_BUDGET.md)** — Configuring reasoning/thinking token budgets per model.
- **[TIERS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/TIERS.md)** — Explanation of OmniRoute's own account/usage tiers.
- **[TROUBLESHOOTING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/TROUBLESHOOTING.md)** — General troubleshooting (742 lines — the biggest catch-all doc; check here first for errors).
- **[UNINSTALL.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/UNINSTALL.md)** — How to fully remove OmniRoute.
- **[USAGE_QUOTA_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/USAGE_QUOTA_GUIDE.md)** — Usage, quota, and spend tracking (user-facing).
- **[USER_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/USER_GUIDE.md)** — The main comprehensive user guide (1313 lines — broadest single doc for "how do I use the dashboard/feature X").
- **[VSCODE-COPILOT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/guides/VSCODE-COPILOT.md)** — Configuring the OmniCopilot VS Code extension.

## Architecture
Internal design docs — read these for "how does X work under the hood" / contributing to core.

- **[ADAPTIVE_ROUTING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/ADAPTIVE_ROUTING.md)** — Routing events, quality feedback loop, explainability of routing decisions.
- **[admission-lanes.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/admission-lanes.md)** — The two admission-lane systems (gating request intake), what gates each, where each reports (issue 9654 context).
- **[ARCHITECTURE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/ARCHITECTURE.md)** — Top-level system architecture (1160 lines — start here for overall design).
- **[AUTHZ_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/AUTHZ_GUIDE.md)** — Authorization model guide.
- **[cluster-decisions.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/cluster-decisions.md)** — ADR-style notes on optional sidecar profiles for clustering.
- **[CODEBASE_DOCUMENTATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/CODEBASE_DOCUMENTATION.md)** — Codebase walkthrough/module map (856 lines).
- **[DESIGN_SYSTEM.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/DESIGN_SYSTEM.md)** — Visual identity / UI design system (colors, components).
- **[MONITORING_SECTIONS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/MONITORING_SECTIONS.md)** — Navigation structure for monitoring & costs dashboard sections.
- **[persistence-backend-boundary.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/persistence-backend-boundary.md)** — ADR: pluggable persistence backend boundary.
- **[QUALITY_GATES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/QUALITY_GATES.md)** — Full reference of CI quality gates (coverage, lint, etc.) — 499 lines.
- **[REPOSITORY_MAP.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/REPOSITORY_MAP.md)** — Map of the repo's folders/modules (585 lines) — good starting point when locating code.
- **[RESILIENCE_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/RESILIENCE_GUIDE.md)** — Circuit breakers, retries, failover resilience patterns.
- **[ROUTER_BACKENDS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/architecture/ROUTER_BACKENDS.md)** — ADR: router backends & embedded services contract.

## Providers
Per-provider integration details.

- **[AGENTROUTER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/AGENTROUTER.md)** — AgentRouter provider setup.
- **[ALIBABA-QWEN-PROVIDER-FAMILIES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/ALIBABA-QWEN-PROVIDER-FAMILIES.md)** — Alibaba/Qwen model family provider notes.
- **[CHATGPT_WEB.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/CHATGPT_WEB.md)** — ChatGPT Web (Codex) web-cookie provider specifics.
- **[CLAUDE_WEB.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/CLAUDE_WEB.md)** — Claude Web cookie provider — the reference implementation for Web Cookie providers (linked from WEB-COOKIE-GUIDE.md).
- **[CURSOR_IMAGE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/CURSOR_IMAGE.md)** — Cursor image-generation provider.
- **[CURSOR-API-KEY-AND-CLI.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/CURSOR-API-KEY-AND-CLI.md)** — Cursor API key provider + Cursor CLI passthrough.
- **[CURSOR-DOCKER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/CURSOR-DOCKER.md)** — Running the Cursor provider inside Docker.
- **[ZED-DOCKER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/providers/ZED-DOCKER.md)** — Zed IDE integration inside Docker.

## Routing

- **[AUTO-COMBO.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/AUTO-COMBO.md)** — Technical reference for the Auto-Combo engine: full 13-factor scoring algorithm, mode-pack weight tables, implementation file paths, API endpoints, self-healing details (744 lines — the deep-dive companion to getting-started/AUTO-COMBO-GUIDE.md).
- **[MODEL_EXPOSURE_LIST.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/MODEL_EXPOSURE_LIST.md)** — Allow/deny list controlling which models are exposed.
- **[QUOTA_SHARE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/QUOTA_SHARE.md)** — Quota-sharing engine across accounts/providers.
- **[REASONING_REPLAY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/REASONING_REPLAY.md)** — Reasoning replay cache (reusing prior reasoning traces).
- **[REASONING_ROUTING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/REASONING_ROUTING.md)** — Routing decisions specific to reasoning-capable models.
- **[STRICT_ZERO_COST.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/STRICT_ZERO_COST.md)** — Mode that strictly routes only to $0-cost providers.
- **[SUBSCRIPTION_LADDER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/routing/SUBSCRIPTION_LADDER.md)** — Subscription-first routing order/logic.

## Compression
Prompt/context compression pipeline.

- **[COMPRESSION_ENGINES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/COMPRESSION_ENGINES.md)** — Available compression engines and their tradeoffs.
- **[COMPRESSION_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/COMPRESSION_GUIDE.md)** — Main prompt-compression user guide (613 lines).
- **[COMPRESSION_LANGUAGE_PACKS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/COMPRESSION_LANGUAGE_PACKS.md)** — Language-specific compression rule packs.
- **[COMPRESSION_RULES_FORMAT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/COMPRESSION_RULES_FORMAT.md)** — Format spec for writing custom compression rules.
- **[CONTEXT_EDITING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/CONTEXT_EDITING.md)** — Delegated context editing (Anthropic-specific feature).
- **[EXTENDING_COMPRESSION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/EXTENDING_COMPRESSION.md)** — How to add new compression engines/rules (649 lines).
- **[RTK_COMPRESSION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/compression/RTK_COMPRESSION.md)** — RTK compression engine specifics (718 lines).

## Frameworks & Integrations

- **[A2A-SERVER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/A2A-SERVER.md)** — Agent-to-Agent (A2A) server documentation.
- **[ACP.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/ACP.md)** — Agent Client Protocol support.
- **[AGENT_PROTOCOLS_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/AGENT_PROTOCOLS_GUIDE.md)** — Overview of all supported agent protocols.
- **[AGENTBRIDGE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/AGENTBRIDGE.md)** — AgentBridge framework (558 lines).
- **[AGENT-SKILLS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/AGENT-SKILLS.md)** — Agent Skills catalog (framework-level, distinct from the `skills\` folder docs below).
- **[CLOUD_AGENT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/CLOUD_AGENT.md)** — Cloud-hosted agent support.
- **[EMBEDDED-SERVICES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/EMBEDDED-SERVICES.md)** — Services embedded directly in OmniRoute (880 lines).
- **[EVALS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/EVALS.md)** — Evaluation (evals) framework.
- **[GAMIFICATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/GAMIFICATION.md)** — Gamification & leaderboard system (1082 lines).
- **[LOCAL_CORPUS_CONTEXT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/LOCAL_CORPUS_CONTEXT.md)** — Local corpus as a context source.
- **[LOG-EXPORT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/LOG-EXPORT.md)** — Exporting logs.
- **[MCP-SERVER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/MCP-SERVER.md)** — OmniRoute's MCP server (461 lines).
- **[MEMORY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/MEMORY.md)** — Memory system (1115 lines).
- **[NOTION_CONTEXT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/NOTION_CONTEXT.md)** — Notion as a context source.
- **[OBSIDIAN_CONTEXT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/OBSIDIAN_CONTEXT.md)** — Obsidian as a context source.
- **[OPEN_SSE_ARCHITECTURE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/OPEN_SSE_ARCHITECTURE.md)** — open-sse subsystem architecture (576 lines).
- **[OPENCODE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/OPENCODE.md)** — OpenCode integration.
- **[PLAYGROUND_STUDIO.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/PLAYGROUND_STUDIO.md)** — Playground Studio feature.
- **[PLUGIN_MARKETPLACE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/PLUGIN_MARKETPLACE.md)** — Plugin marketplace.
- **[PLUGIN_SDK.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/PLUGIN_SDK.md)** — SDK for building plugins.
- **[PLUGINS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/PLUGINS.md)** — CLI plugin system.
- **[RADAR.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/RADAR.md)** — Free-model catalog/discovery ("Radar") — 763 lines.
- **[SEARCH_TOOLS_STUDIO.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/SEARCH_TOOLS_STUDIO.md)** — Search tools studio feature.
- **[SKILLS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/SKILLS.md)** — Skills framework (core mechanics — see also `skills\` folder for per-skill docs).
- **[TRAFFIC_INSPECTOR.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/TRAFFIC_INSPECTOR.md)** — Traffic inspection/debugging tool (499 lines).
- **[WEBHOOKS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/frameworks/WEBHOOKS.md)** — Webhooks support.

## Security

- **[AGENTROUTER_WAF.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/AGENTROUTER_WAF.md)** — WAF for agentrouter.org.
- **[BAN_DETECTION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/BAN_DETECTION.md)** — Account-ban / banned-keyword detection.
- **[CLI_TOKEN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/CLI_TOKEN.md)** — CLI machine-ID token auth.
- **[COMPLIANCE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/COMPLIANCE.md)** — Compliance & audit notes.
- **[CORS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/CORS.md)** — CORS configuration.
- **[EGRESS_POLICY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/EGRESS_POLICY.md)** — Egress IP family (IPv4/IPv6) policy.
- **[ERROR_SANITIZATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/ERROR_SANITIZATION.md)** — Error message sanitization (avoiding leaks).
- **[GUARDRAILS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/GUARDRAILS.md)** — Guardrails system (890 lines — largest security doc).
- **[MITM-TPROXY-DECRYPT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/MITM-TPROXY-DECRYPT.md)** — MITM/TPROXY transparent decrypt setup (398 lines).
- **[PUBLIC_CREDS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/PUBLIC_CREDS.md)** — Handling publicly-exposed credentials.
- **[ROUTE_GUARD_TIERS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/ROUTE_GUARD_TIERS.md)** — Route guard tier system.
- **[SOCKET_DEV_FINDINGS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/SOCKET_DEV_FINDINGS.md)** — Supply-chain finding attestation (Socket.dev).
- **[STEALTH_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/STEALTH_GUIDE.md)** — Stealth/anti-detection guide.
- **[SUPPLY_CHAIN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/security/SUPPLY_CHAIN.md)** — Supply-chain security gates.

## Reference
Exhaustive/lookup-style docs.

- **[API_REFERENCE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/API_REFERENCE.md)** — Full API reference (1777 lines — largest single reference doc).
- **[CLI-TOOLS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/CLI-TOOLS.md)** — All CLI tools reference (799 lines).
- **[EMBEDDINGS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/EMBEDDINGS.md)** — Embeddings client runbook.
- **[ENVIRONMENT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/ENVIRONMENT.md)** — Every environment variable (1632 lines / 355KB — the biggest file in the repo; search this for any env var question).
- **[FEATURE_FLAGS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/FEATURE_FLAGS.md)** — All feature flags.
- **[FREE_PROXIES_API.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/FREE_PROXIES_API.md)** — Free proxies API.
- **[FREE_TIERS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/FREE_TIERS.md)** — Full audited free-tier/free-model catalog (332 lines — the detailed backing data for getting-started/FREE-TIERS-GUIDE.md).
- **[PROVIDER_PLUGIN_MANIFEST.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/PROVIDER_PLUGIN_MANIFEST.md)** — Manifest spec for provider plugins.
- **[PROVIDER_REFERENCE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/PROVIDER_REFERENCE.md)** — Full reference of all ~226+ providers (450 lines).
- **[RELAY_BACKEND_STRATEGY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/RELAY_BACKEND_STRATEGY.md)** — Relay backend strategy.
- **[RELAY_TROUBLESHOOTING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/reference/RELAY_TROUBLESHOOTING.md)** — Relay-specific troubleshooting.

## Ops / Deployment

- **[BRANCH_PROTECTION_MAIN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/BRANCH_PROTECTION_MAIN.md)** — Branch protection rules for `main`.
- **[BRANCHING_MODEL.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/BRANCHING_MODEL.md)** — Branching & release model.
- **[CONTRIBUTION_GOLDEN_PATH.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/CONTRIBUTION_GOLDEN_PATH.md)** — The recommended PR workflow (linked from the PR template).
- **[COVERAGE_PLAN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/COVERAGE_PLAN.md)** — Test coverage plan/roadmap.
- **[DATABASE_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/DATABASE_GUIDE.md)** — Database schema & operations (659 lines).
- **[FLY_IO_DEPLOYMENT_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/FLY_IO_DEPLOYMENT_GUIDE.md)** — Fly.io deployment.
- **[HOMOLOGATION.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/HOMOLOGATION.md)** — `npm run homolog` homologation suite.
- **[MERGE_TRAIN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/MERGE_TRAIN.md)** — Merge queue / manual merge-train runbook.
- **[MONITORING_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/MONITORING_GUIDE.md)** — Monitoring & observability (548 lines).
- **[PROXY_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/PROXY_GUIDE.md)** — Proxy guide (868 lines).
- **[QUALITY_GATE_PLAYBOOK.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/QUALITY_GATE_PLAYBOOK.md)** — Quality-gate critical-assessment/replication playbook (316 lines).
- **[REDIS_PRODUCTION_CONFIG.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/REDIS_PRODUCTION_CONFIG.md)** — Redis production config.
- **[RELEASE_CHECKLIST.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/RELEASE_CHECKLIST.md)** — Release checklist.
- **[RELEASE_GREEN.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/RELEASE_GREEN.md)** — Keeping the release branch/queue green.
- **[RUNNER_BOX.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/RUNNER_BOX.md)** — Self-hosted CI runner box ops (.113 pool).
- **[SQLITE_RUNTIME.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/SQLITE_RUNTIME.md)** — SQLite runtime resolution notes.
- **[TUNNELS_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/TUNNELS_GUIDE.md)** — Tunnels guide (ngrok-style remote access).
- **[VM_DEPLOYMENT_GUIDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/ops/VM_DEPLOYMENT_GUIDE.md)** — VM deployment with Cloudflare.

Also: **[contrib/podman/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/contrib/podman/README.md)** (Podman deployment), **[contrib/vps/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/contrib/vps/README.md)** (headless Linux VPS deployment), **[docker/vnc-browser/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docker/vnc-browser/README.md)** (browser-login container), **[electron/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/electron/README.md)** (Electron desktop app internals).

## Skills
CLI capability docs, one per `omniroute` CLI subsystem (all under `skills/<name>/SKILL.md`, mostly short "Overview" docs).

- [cli-a2a](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-a2a/SKILL.md) · [cli-backup-sync](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-backup-sync/SKILL.md) · [cli-batches](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-batches/SKILL.md) · [cli-chat](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-chat/SKILL.md) · [cli-compression](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-compression/SKILL.md)
- [cli-contexts](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-contexts/SKILL.md) · [cli-cost-usage](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-cost-usage/SKILL.md) · [cli-eval](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-eval/SKILL.md) · [cli-health](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-health/SKILL.md) · [cli-keys](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-keys/SKILL.md)
- [cli-mcp](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-mcp/SKILL.md) · [cli-models](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-models/SKILL.md) · [cli-plugins-skills](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-plugins-skills/SKILL.md) · [cli-policy-audit](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-policy-audit/SKILL.md) · [cli-providers](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-providers/SKILL.md)
- [cli-resilience](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-resilience/SKILL.md) · [cli-routing](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-routing/SKILL.md) · [cli-serve](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-serve/SKILL.md) · [cli-setup](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-setup/SKILL.md) · [cli-skill-collector](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-skill-collector/SKILL.md)
- [cli-tunnel](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/cli-tunnel/SKILL.md) · [config-codex-cli](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/config-codex-cli/SKILL.md) · [omni-agents-a2a](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-agents-a2a/SKILL.md) · [omni-api-keys](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-api-keys/SKILL.md) · [omni-auth](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-auth/SKILL.md)
- [omni-budget](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-budget/SKILL.md) · [omni-cache](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-cache/SKILL.md) · [omni-cli-tools](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-cli-tools/SKILL.md) · [omni-combos-routing](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-combos-routing/SKILL.md) · [omni-compression](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-compression/SKILL.md)
- [omni-context-rtk](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-context-rtk/SKILL.md) · [omni-db-backups](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-db-backups/SKILL.md) · [omni-github-skills](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-github-skills/SKILL.md) · [omni-inference](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-inference/SKILL.md) (784 lines — largest skill doc) · [omni-mcp](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-mcp/SKILL.md)
- [omni-models](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-models/SKILL.md) · [omni-providers](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-providers/SKILL.md) · [omni-proxies](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-proxies/SKILL.md) · [omni-resilience](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-resilience/SKILL.md) · [omni-settings](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-settings/SKILL.md) (415 lines)
- [omni-sync-cloud](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-sync-cloud/SKILL.md) · [omni-tunnels](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-tunnels/SKILL.md) · [omni-usage-logs](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-usage-logs/SKILL.md) · [omni-version-manager](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-version-manager/SKILL.md) (625 lines) · [omni-webhooks](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/omni-webhooks/SKILL.md)
- [ponytail](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/ponytail/SKILL.md)

Plus **[skills/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/skills/README.md)** — index/overview of the skills system itself.

## Plans

- **[11690-anysearch-provider-integration.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/plans/11690-anysearch-provider-integration.md)** — Plan for AnySearch provider integration (PR 11690).
- **[7778-hierarchical-admission.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/plans/7778-hierarchical-admission.md)** — Hierarchical admission cleanup plan (issue 7778).

## Repo meta / contributing / misc

- **[AGENTS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/AGENTS.md)** (root) — OmniRoute agent guide (748 lines).
- **[CLAUDE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/CLAUDE.md)** — Claude-specific repo instructions.
- **[GEMINI.md](https://github.com/diegosouzapw/OmniRoute/blob/main/GEMINI.md)** — Gemini-specific repo instructions.
- **[CODE_OF_CONDUCT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/CODE_OF_CONDUCT.md)** — Contributor Covenant.
- **[CONTRIBUTING.md](https://github.com/diegosouzapw/OmniRoute/blob/main/CONTRIBUTING.md)** — How to contribute (415 lines).
- **[README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/README.md)** (root) — Main project README (1672 lines).
- **[ROADMAP.md](https://github.com/diegosouzapw/OmniRoute/blob/main/ROADMAP.md)** — Project roadmap.
- **[SECURITY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/SECURITY.md)** — Security policy (vuln reporting).
- **[THIRD_PARTY_NOTICES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/THIRD_PARTY_NOTICES.md)** — Third-party license notices.
- **[CHANGELOG.md](https://github.com/diegosouzapw/OmniRoute/blob/main/CHANGELOG.md)** — Full changelog (13727 lines — do not open wholesale; search/grep for a version instead).
- **[.github/copilot-instructions.md](https://github.com/diegosouzapw/OmniRoute/blob/main/.github/copilot-instructions.md)** — PR/coverage requirements for Copilot-assisted PRs (60% coverage gate, test-with-fix workflow).
- **[.github/pull_request_template.md](https://github.com/diegosouzapw/OmniRoute/blob/main/.github/pull_request_template.md)** — PR template, links to Contribution Golden Path.
- **[docs/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/README.md)** — Docs folder's own index/README.
- **[docs/DEVELOPER-ENVIRONMENT.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/DEVELOPER-ENVIRONMENT.md)** — Dev environment notes.
- **[docs/DEVIN_CLAUDE_BRIDGE.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/DEVIN_CLAUDE_BRIDGE.md)** — Devin↔Claude bridge notes.
- **[docs/diagrams/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/diagrams/README.md)** — Diagrams folder guide.
- **[docs/assets/flags/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/assets/flags/README.md)** — Flag icon assets.
- **[docs/comparison/OMNIROUTE_VS_ALTERNATIVES.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/comparison/OMNIROUTE_VS_ALTERNATIVES.md)** — Competitive comparison.
- **[docs/OMNIROUTE_ALLOCATION_HANDOFF.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/OMNIROUTE_ALLOCATION_HANDOFF.md)** / **[OMNIROUTE_PROVIDER_FAILOVER.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/OMNIROUTE_PROVIDER_FAILOVER.md)** / **[OMNIROUTE_QUOTA_TELEMETRY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/OMNIROUTE_QUOTA_TELEMETRY.md)** / **[OMNIROUTE_ROUTING_POLICY.md](https://github.com/diegosouzapw/OmniRoute/blob/main/docs/OMNIROUTE_ROUTING_POLICY.md)** — Very short (9-17 line) stub/handoff notes.
- **[bin/cli/CONVENTIONS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/bin/cli/CONVENTIONS.md)** — Internal CLI coding conventions.
- **[bin/cli/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/bin/cli/README.md)** — CLI internals overview.
- **[open-sse/mcp-server/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/open-sse/mcp-server/README.md)** — open-sse MCP server (689 lines).
- **[open-sse/services/AGENTS.md](https://github.com/diegosouzapw/OmniRoute/blob/main/open-sse/services/AGENTS.md)** — open-sse routing engine & cross-cutting services agent notes.
- **[examples/plugins/langfuse/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/examples/plugins/langfuse/README.md)** — Langfuse plugin example.
- **[examples/quickstart/README.md](https://github.com/diegosouzapw/OmniRoute/blob/main/examples/quickstart/README.md)** — Quickstart code examples.

---

## Usage
Ask me things like "where's compression rule syntax documented" or "how does auto-combo scoring work" — I'll check this index, open the 1-3 relevant files, and answer from the actual content (not from this summary). This file is a map only; some entries (especially Architecture/Reference/Security, which I haven't read in full yet) are titled from headings/context rather than full-content review — flag me if one looks off and I'll verify against the source.

Note: these links point to the **public GitHub repo** (`main` branch), not your local clone at `C:\Dev\Servers\OmniRoute\repo` — content may drift from your local checkout if it's on a different branch or has uncommitted changes.
