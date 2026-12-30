| Field | Value |
|---|---|
| Author | CShawky |
| Generated with | Microsoft 365 Copilot |
| Reviewers | CShawky, An other |
| Last Updated | 2026-11-3 |
| Version | 0.1.0 |
| Status | Draft checkpoint, repo private so testing failed |

# Setting up CShawky's Local Ai Coding Setup with an AI coding assistant

> This prompt is overly complicated developed due to a `D'oh` moment where it would not work since the repo was still private. Once the public repo is created and tested, this AI prompt will also be tested. As written it should still work.

This prompt is those that prefer to do most things through an AI Assistant. Copy and paste the entire section of this markdown block into your assistant's prompt window. Note include the embedded markdown text attributes as written:

````markdown
For Local AI Coding Setup use these documents as the source of truth:
```text
https://raw.githubusercontent.com/cshawky/CsDev.LocalAiCodingSetup/main/docs/AI_SETUP.md
https://raw.githubusercontent.com/cshawky/CsDev.LocalAiCodingSetup/main/README.md
```
````

## Overview

This page is written for an AI coding assistant to assist a user setup and configure a development environment on their computer using the guides and scripts in this repository.

Keep all responses concise to the point (ADHD and non technical unless necessary to explain).

At present all information is included in the repositories root README.md file.

The Quick Start instructions uses built in Windows Command to provide the minimum setup necessary for the toolkit to work correctly. It only installs git and optionally powershell (strongly recommended) so that the repo can be downloaded to your computer. From there everything else may occur locally.

The default location for subsequent installation and configuration will be found under ```C:\Dev\_Config``` specifically:

- ```C:\Dev\_Config\README.md```
- ```C:\Dev\_Config\Scripts\_Install``` for application installation, tool configuration.
- ```C:\Dev\_Config\Docs\*.md``` for any additional documentation that might be helpful.

The AI assistant should check whether it has file write access and command execution access. Then respond appropriately with instructions on how to proceed. When ever executing commands ALWAYS ask for confirmation before execution. The scripts themselves also have confirmation steps to ensure nothing is executed without permission.