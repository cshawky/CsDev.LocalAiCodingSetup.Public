# CsDev: Local AI Coding Setup

**Version:** 0.1.1 | **Updated:** 2026-12-28 | **Status:** Under active development and testing

**Build a repeatable Windows development environment instead of configuring every machine by hand.** CsDev combines PowerShell 5.1 automation, WinGet package manifests, shared script libraries and configuration conventions for home, shared and isolated engineering workstations. It also provides a framework for experimenting with local and hosted AI coding agents.

The repository is public; private settings, credentials, projects and models are kept separately.

## 🚧 Under Construction 🚧

> **Work in progress:** Script interfaces and folder layout are evolving. Review changes and run validation before using on a production or shared computer.

## What this repository gives you

| Capability | Concrete implementation |
|---|---|
| Bootstrap a workstation | `0-0-quick-setup.cmd` installs PowerShell and Git, clones this repo as `_Config`, and invokes the setup sequence with prompts to allow you to abort at any time. |
| Repeatable tool provisioning | `Packages.psd1`, private overrides, and package install/uninstall scripts support an ordered, configurable tool inventory. |
| Shared automation | `CsLib.All-Modules.ps1` and `_Include` provide logging, paths, elevation and reusable operations rather than duplicating code. |
| Private Repo | Creates `_Private` to hold everything private and your tailored scripts, info et al. This public repo and your private repo work together to maintain your development environment. |
| Consistent workspace layout | Structure scripts and configuration conventions organise `_Config`, `_Private`, agents, models, servers and test locations. |
| Inspect and share scripts | `Copy-Scripts-to-Txt.ps1` exports version-tagged text copies from the shortcut's working folder. |
| Work toward isolation | Separate agent harness, model router and model providers enable network boundaries to be designed and tested. |

**Evidence boundary:** These are repository components and documented workflows, not a claim that every script or offline deployment path has passed end-to-end testing. See [installation](./Scripts/_Install/README.md) and [package management](./Scripts/_Install/README_Packages.md) for scope and known limitations.

## Quick start

**Windows, administrator access, internet connection and WinGet are required for the initial bootstrap.** Default development root: `C:\Dev`.

1. Open [**`0-0-quick-setup.cmd`**](./Scripts/_Install/0-0-quick-setup.cmd) and review the commands and `CSDEV_DRV` drive setting.
2. Download the batch file and run it from an elevated Command Prompt. Copy and paste direct from this repo into the command prompt also works. It installs PowerShell and Git, clones this repository to `C:\Dev\_Config`, and starts the installation workflow.
3. Follow the prompts. For manual installation, updates or troubleshooting, use the [installation guide](./Scripts/_Install/README.md).

**Already cloned?** Run `Scripts\_Install\0-0-quick-setup.cmd` only after reviewing its bootstrap actions; use the [installation guide](./Scripts/_Install/README.md) for maintenance rather than assuming bootstrap is an idempotent upgrade command.

## Documentation

| Guide | Use it for |
|---|---|
| [Installation and maintenance](./Scripts/_Install/README.md) | Setup sequence, scripts, updates, troubleshooting, TXT exports |
| [Package management](./Scripts/_Install/README_Packages.md) | PSD1 manifests, machine/user scope, package install/uninstall, Excel inventory |
| [Colibri](./Scripts/Colibri/README.md) | Local inference experiments and configuration |
| [OmniRoute](./Scripts/OmniRoute/README.md) | Model routing configuration |
| [GitHub](./Scripts/GitHub/README.md) | Git and GitHub integration |
| [Development history](./Docs/Development-History.md) | Earlier experiments, hardware notes and superseded instructions |

---

## How the environment fits together

The target architecture is aimed to provide a flexible yet secure software development environment for home or small work team. It follows the Australian Signals Directorate guidelines for securing the agent harness with practical limitations and caveats that you can address with an unlimited budget.

For a home installation you pretty much have one workstation, hopefully with lots of disk and memory. Securing the Agent Harness is most important, utilise a VM as a minimum. Host that VM on a separate computer behind a firewall (stateful and with deep inspection if you can afford it). One assumes your agentic environment is heavy (needs lots of apps) so a docker setup is not going to cut it. If your workstation is limited, focus on the agent configuration to limit what damage it can do. Do not blindly download skills and agents without validating the source and content. A security focused section will form part of this repo eventually.

### Workstation, Agent Harness and Model Access

```mermaid
---
config:
  layout: dagre
---

flowchart LR

  USER1["Software Engineer (SE)"]
  EWS1["Test Workstation"]
  LAB1["Test Equipment"]
  EDL1["Host Workstation"]
  DBX1["Model Providers<br>(Local, Corporate, Cloud)"]
  OMNI1["Model Router<br>Security and Monitoring<br>(OmniRoute)"]
  AGENT1["Agent Harness (Restricted VM)"]
  REPO1["Software Repository<br>(GitHub, Bitbucket)"]
  CHAT["Cost Effective<br>Advanced Chat<br>e.g. 365 Copilot Subscription"]
  INTERNET["Internet"]

    USER1 --> EDL1
    USER1 --> EWS1
    EWS1 --> LAB1
    USER1 --> |Secure Access| AGENT1
    REPO1 <--> EDL1
    REPO1 <--> EWS1
    EDL1 --->|Plan Only| CHAT
    AGENT1 --> |Agentic| OMNI1
    EDL1 -.->|Plan Only| OMNI1
    EDL1 --> INTERNET
    OMNI1 --> DBX1
  
    style INTERNET fill:red,color:#FFFFFF,stroke:#1F4E79
    style USER1 fill:pink,color:#FFFFFF,stroke:#1F4E79
    style EDL1 fill:#4F81BD,color:#FFFFFF,stroke:#1F4E79
    style AGENT1 fill:red,color:#FFFFFF,stroke:#C65911
    style EWS1 fill:#70AD47,color:#FFFFFF,stroke:#385723
    style LAB1 fill:#70AD47,color:#FFFFFF,stroke:#385723
    style REPO1 fill:#8064A2,color:#FFFFFF,stroke:#4F3B69
    style DBX1 fill:#5B9BD5,color:#FFFFFF,stroke:#2F5597
    style CHAT fill:#5B9BD5,color:#FFFFFF,stroke:#2F5597
    style OMNI1 fill:orange,color:#FFFFFF,stroke:#1F4E79
```

### Network-connected and restricted-workstation deployment

```mermaid
---
config:
  layout: dagre
---

flowchart LR

   USER1["Software Engineer"]
   EDL1["Host Workstation"]
   EWS1["Test Workstation"]
   LAB1["Test Environment"]
   AGENT1["Restricted Workstation<br>(Agent Harness)"]
   OMNI1["Model Router<br>(e.g. OmniRoute)"]
   DBX1["Local Models"]
   DBX2["Enterprise Models"]
   BBL["Local Repository"]

   subgraph INTERNET["The Internet"]
      BBE["External Repository<br>(GitHub, Bitbucket)"]
      APPSE["Application/Tools<br>(VS, Python, Node.js et al)"]
      DBXE["External Models<br>(Claude, Antigravity, OpenAI, Databricks)"]
   end
   USER1 --> EDL1
   USER1 --> LAB1
   USER1 --> EWS1
   EWS1 --> LAB1
   EDL1 --> BBE
   EWS1 --> BBL
   EDL1 --> BBL
   EDL1 -.-> |Plan Mode Only| OMNI1
   EDL1 --> |Access and Download| APPSE
   EDL1 --> |Restricted Data Transfer<br>Git Export/Imports, SCP| AGENT1
   USER1 --> |Secure Acccess| AGENT1
   AGENT1 --> OMNI1
   OMNI1 --> DBX1
   OMNI1 --> DBXE
   OMNI1 --> DBX2

    style AGENT1 fill:red,color:#FFFFFF,stroke:#1F4E79
    style APPSE fill:red,color:#FFFFFF,stroke:#1F4E79
    style USER1 fill:pink,color:#FFFFFF,stroke:#1F4E79
    style OMNI1 fill:orange,color:#FFFFFF,stroke:#1F4E79
    style EDL1 fill:#4F81BD,color:#FFFFFF,stroke:#1F4E79
    style EWS1 fill:#209040,color:#FFFFFF,stroke:#1F4E79
    style LAB1 fill:#209040,color:#FFFFFF,stroke:#1F4E79
    style BBE fill:#8064A2,color:#FFFFFF,stroke:#4F3B69
    style BBL fill:#8064A2,color:#FFFFFF,stroke:#4F3B69
    style DBX1 fill:#5B9BD5,color:#FFFFFF,stroke:#2F5597
    style DBX2 fill:#5B9BD5,color:#FFFFFF,stroke:#2F5597
    style DBXE fill:#5B9BD5,color:#FFFFFF,stroke:#2F5597
```

The agent harness is treated as a lower-trust execution boundary. The model router separates model access from agent execution, while testing and production remain distinct. Detailed assumptions and earlier design discussion are retained in [development history](./Docs/Development-History.md).

## Architecture and security

The configuration is intended to support both network-connected development and environments with restricted or no internet access. The components are logically distinct:

- **Host workstation:** Developer IDEs, review and planning tools.
- **Agent harness:** Coding agents with controlled execution and least privilege; ideally isolated from sensitive systems.
- **Model router:** Controlled access between agents and local, corporate or hosted inference providers.
- **Model providers:** Independent local model servers or hosted subscriptions.
- **Repositories and test systems:** Source control and validation environments separated from production.

The [archived architecture notes](./Docs/Development-History.md#archived-installation-architecture-and-design-notes-from-_install-readme-v027) retain the longer early design discussion.

**Design principles:** defence in depth; no unreviewed agent access to production; controlled source transfer and network egress; per-user secrets; human review before deployment. A restricted agent VM and separate test equipment are *architecture targets*, not claims that every installation implements them.

## Repository layout

| Path | Responsibility |
|---|---|
| `_Config\Scripts\_Install` | Installation and maintenance entry points |
| `_Config\Scripts\_Include` | Shared PowerShell library |
| `_Config\Scripts\_Templates` | Standard script templates |
| `_Config\Scripts\<Tool>` | Tool-specific configuration and automation |
| `..\_Private` | Private settings and machine/user overrides; manage separately |
| `..\Agents`, `..\Models`, `..\Servers`, `..\Temp`, `..\Test` | Typical runtime/development areas, not part of this public repository |

The directory layout above is a **convention**, not a verified inventory of every currently generated directory. The installation scripts remain the implementation reference.

### Default Development Layout

The structure scripts and configuration conventions aim to establish a workspace of this form. This is an **illustrative target**, not a verified snapshot of `2-1-create-dev-structure.ps1` output; optional folders depend on installation choices.

```text
C:\Dev\
|-- _Config\                 Public configuration repository (this repo)
|   |-- README.md
|   |-- Docs\
|   `-- Scripts\
|       |-- _Install\       Bootstrap and maintenance
|       |-- _Include\       Shared PowerShell library
|       |-- _Templates\     Standard script templates
|       |-- Colibri\
|       |-- OmniRoute\
|       `-- ...             Other tool-specific scripts
|-- _Private\                Private configuration (your separate repository)
|-- Agents\                  Agent runtimes
|-- Servers\                 Inference and routing services
|-- Models\                  Model storage
|-- Temp\                    Logs and temporary output
|-- Test\                    Test workspace
`-- VS\                      Development projects for Visual Studio, VSCode
```

The original, more extensive folder proposal and its historical assumptions are retained in [development history](./Docs/Development-History.md). For the actual provisioning sequence, consult the [installation script reference](./Scripts/_Install/README.md).

## Current status and limitations

- PowerShell automation and PSD1 package manifests are under active refactoring, with machine-first deployment as the target for shared workstations.
- Offline acquisition, controlled transfer and repeatable upgrades are design goals; do not assume a complete air-gapped installer is available.
- Local inference and agent/model routing options remain under evaluation; no particular inference provider is required by this repository.
- Installation behaviour, package scopes and links should be validated against the current scripts before use.

## Participate

Feedback and corrections: [Discussions](https://github.com/cshawky/CsDev.LocalAiCodingSetup/discussions) and [Issues](https://github.com/cshawky/CsDev.LocalAiCodingSetup/issues).

Related work: [CsTool.Logger](https://github.com/cshawky/CsTool.Logger) and [STM32CubeMX](https://github.com/cshawky/STM32CubeMX).
