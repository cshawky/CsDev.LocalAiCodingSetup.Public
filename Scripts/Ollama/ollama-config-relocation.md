# Relocating Ollama's storage into the Config repo setup

## 🚧 Under Construction 🚧

## Key fact

Ollama has **no central settings file/folder**. Everything is controlled by
environment variables that the server reads once at `ollama serve` startup.
So "point Ollama at my Config folder" really means: set the right env vars
persistently on Windows, and keep the script that sets them under version
control in the Config repo.

## What actually moves

- **Models** (`OLLAMA_MODELS`) - the only storage location that's meant to move.
  Set to `C:\Dev\Models\GGUF\Ollama`.
- **Keys/history** (`~/.ollama`, e.g. `id_ed25519`) - not relocatable via env
  var. If you want this under version control too, use a directory junction:

```powershell
  # one-time, run as Administrator, with Ollama fully quit
  Move-Item "$env:USERPROFILE\.ollama" "C:\Dev\Config\ollama-home"
  cmd /c mklink /J "$env:USERPROFILE\.ollama" "C:\Dev\Config\ollama-home"
```

  (Optional - only do this if you actually want the ssh key/history tracked
  or backed up with the repo. Don't commit the private key to git if it's
  public.)

## Steps

1. Run `Scripts\Set-Ollama-Env.ps1` (added to the Config repo) with Administrator
   privileges - sets `OLLAMA_MODELS` as a persistent **Machine** environment
   variable (applies to all users on the computer).
   - Script checks if variable is already set before changing it.
   - Script optionally creates directory junction for `.ollama` (commented out
     by default - uncomment in script if needed).
2. Quit Ollama from the system tray, relaunch it (or open a new terminal)
   so it picks up the new env var - Ollama only reads env vars at startup.
3. Verify: `ollama list` should show the models already under
   `C:\Dev\Models\GGUF\Ollama` (if any exist there), and any new
   `ollama pull` will write there.

## Script features

- **Environment variable checks**: Does not overwrite if already set correctly.
- **Directory junction checks**: Verifies junction exists before attempting to
  move/link `.ollama` directory.
- **Logging**: Uses `LogMessage`, `LogError`, and `LogWarning` functions for
  clear progress output.
- **Ollama process check**: When relocating `.ollama`, verifies Ollama is not
  running (required for safe move).
- **Machine scope**: Sets variables for all users on the computer
  (requires Administrator).

## Other useful vars (left commented in the script)

| Var | Purpose |
|---|---|
| `OLLAMA_HOST` | bind address, e.g. `0.0.0.0:11434` for LAN access |
| `OLLAMA_KEEP_ALIVE` | how long a model stays loaded in memory |
| `OLLAMA_CONTEXT_LENGTH` | default context window |
| `OLLAMA_FLASH_ATTENTION` | `1`/`0` to force on/off (auto-detected if unset) |

## Re-running the script

Safe to run multiple times. The script will:

- Skip creating directories that already exist.
- Skip setting env vars already correctly set.
- Skip junction creation if already exists.
- Report status clearly for each operation.
