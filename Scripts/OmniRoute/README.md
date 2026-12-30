---
version: 3.8.40
lastUpdated: 2026-06-28
author: cshawky (AI generated)
---
# OmniRoute Configuration Guide

## 🚧 Under Construction 🚧

To return to the main repository documentation click [README.md](../../README.md).

## OmniRoute Document Index

With OmniRoute a prompt experiment was done to use claude code with OmniRoute free tier to generate a Markdown file that could be used as an efficient search for topics available in the OmniRoute documentation.

The experiment was constructed but not yet fully exercised. Give it a go:

- [OmniRoute Setup](./README.md) being this document
- [Agent Search Prompt](./omniroute-index-prompt.md)
- [User Search Index -> Local Repo](./OmniRoute-Indiex-Local-Repo.md)
- [User Search Index -> GitHub Repo](Omniroute-Index-Github.md)

Manual search is achieved by opening either [User Search Index](./OmniRoute-Indiex-Local-Repo.md) or [User Search Index](Omniroute-Index-Github.md).

AI Assisted search is achieved by asking your AI Chatbot to find the relevant documents using the index file [Agent Search Prompt](./omniroute-index-prompt.md).

## OmniRoute Installation

This section describes how to install OmniRoute using my Configuration toolset.

### Installation

Refer to the [Development Environment Installation README.md](../_~_Install/README.md) for full instructions. OmniRoute is installed as part of the main installation.

### Running the OmniRoute Server

The Scripts home folder contains desktop shortcuts for starting and stopping OmniRoute and Claude Code.
![alt text](assets/Script-Desktop-Shortcuts.png)

These shortcuts access powershell scripts in ```$CONFBASE/scripts/omniroute/```
To run the OmniRoute Server use powershell script ```./Start-OmniRoute-Server.ps1```.
To run Claude Code with OmniRoute use ```./Start-OmniRoute-Claude-Code.ps1```.

OmniRoute will auto-configure Claude Code. However, the development environment has additional settings for claude to improve claude configuration management and prevent claude-code from switching away from OmniRoute to Anthropic models directly. The preferred setup for Claude Code is for all models to be accessed through the one model router OmniRoute.
