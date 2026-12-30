# GIT Repo configuration

## Repository .gitignore file

This file may be used as a template.

See Dev\~Config\.gitignore

```text
# --- Secrets / credentials ---
*.env
.env.*
**/secrets.*
**/*api_key*
**/*token*
huggingface_hub_token.txt

# --- Model files & weights (never belong in this repo) ---
*.safetensors
*.gguf
*.bin
*.pt
*.onnx
**/Models/**
**/GLM-5.2/**
**/DeepSeek-V4-Flash/**
**/OLMoE/**
**/Inkling/**

# --- Colibri build artifacts & learned caches ---
*.exe
*.dll
*.o
*.obj
.coli_usage
.coli_kv
**/Colibri/repo/**
**/Colibri/bin/**

# --- Conda / Python ---
__pycache__/
*.pyc
.conda/
envs/

# --- Visual Studio / VS Code local state ---
.vs/
bin/
obj/
*.user
*.suo
.vscode/*.log

# --- OS / editor noise ---
Thumbs.db
desktop.ini
*.swp
*.bak
*.tmp

# --- Logs, benchmarks, run output ---
*.log
iobench_results/
```

## Applications on my environment

The following applications are amongst those used on my development environments:- Windows 11, Server 2019

- Powershell 5.1 or newer
- 7-Zip
- Notepad++
- Git for Windows (https://gitforwindows.org/)
- GitHub Desktop
- TortoiseGit
- TortoiseSVN
- Microsoft Visual Studio Enterprise 2026
- Microsoft Visual Studio Code
- UEStudio
- Anaconda Navigator (PowerShell prompt added)
- Doxygen
- GitHub Copilot
- Graphviz
- WinMerge
- GitHub Repository
- Private Virtual Server with VisualSVN
- MSYS2 (https://www.msys2.org/)
- Colibri [JustVugg/colibri](https://github.com/JustVugg/colibri)
- OmniRoute [diegosouzapw/OmniRoute](https://github.com/diegosouzapw/OmniRoute)
- LM Studio
- Ollama
