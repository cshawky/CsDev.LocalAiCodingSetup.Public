<img src="https://raw.githubusercontent.com/JustVugg/colibri/main/assets/colibri-logo.svg" width="560" alt="colibrì: tiny engine, immense model">

# Colibri LLM Server


<p align="center">
  <a href="https://justvugg.github.io/colibri"><img src="https://img.shields.io/badge/website-justvugg.github.io%2Fcolibri-1f6feb" alt="Website"></a>
  <a href="https://github.com/JustVugg/colibri/releases"><img src="https://img.shields.io/github/v/release/JustVugg/colibri?color=2ea043" alt="Latest release"></a>
</p>

**Tiny engine, immense model.** colibri runs very large open models on the
machine you already have. A mixture-of-experts model of hundreds of billions of
parameters uses only a small part of itself for each token, so colibri keeps
that part in RAM and reads the rest, the experts, from the disk when the model
asks for them. Pure C, one file per model family, no GPU required.

Thirteen engines run today. Ten are for language models:

- **GLM-5.2/5.3**
- **GLM-5.3-Flash**
- **Inkling**
- **Kimi K3**
- **DeepSeek V4 Flash**
- **DeepSeek V4.1 Flash**
- **MiMo-V2.6 Flash** (and Pro)
- **Qwen3.8-Flash-Next**
- **Qwen3.6** (which also runs Qwen3-Coder and the dense Qwen3.8-27B)
- **OLMoE**.
- One draws pictures: **Qwen-Image-2.1**
- Two answer decisions: **Laya** and **GLiNER2.5-Decide**
- with a third decision model, **Clef**, on the Qwen3.6 engine

Full details at [https://github.com/JustVugg/colibri](https://github.com/JustVugg/colibri)

### GLM-5.2

Use the pre-converted int4, group-scaled (gs64) container with int8 MTP heads — avoid older
per-row int4 mirrors from other uploaders (worse quality, known repetition/non-termination bugs):
```
conda activate colibri
python -m pip install -U "huggingface_hub[hf_transfer]"
$env:HF_HUB_ENABLE_HF_TRANSFER = "1"
hf download mastouri/GLM-5.2-colibri-int4-g64-with-int8-mtp --local-dir C:\Dev\Models\Colibri\GLM-5.2
```
Download into: `C:\Dev\Models\Colibri\GLM-5.2\` (~372 GB). Resumable — rerun the same command
if it stops. If converting from the FP8 source yourself instead of using the pre-built
container:
```
coli convert --model C:\Dev\Models\Colibri\GLM-5.2
```
This is resumable and never needs the full ~756 GB source on disk at once.

### DeepSeek V4 Flash

No conversion needed — streams the official sharded checkpoint directly (routed experts stay
native fp4, dense stays fp8). 

Download into: `C:\Dev\Models\Colibri\DeepSeek-V4-Flash\` (~167 GB).
```
cd C:\Dev\Colibri\repo\c
make deepseek-v4
python ./coli run --model C:\Dev\Models\Colibri\DeepSeek-V4-Flash --ram 22 "What is the capital of Australia?"
python ./coli chat --model C:\Dev\Models\Colibri\DeepSeek-V4-Flash --ram 22
python ./coli serve --model C:\Dev\Models\Colibri\DeepSeek-V4-Flash --ram 22
python ./coli web --model C:\Dev\Models\Colibri\DeepSeek-V4-Flash --ram 22
```

### OLMoE

Convert with the bundled script, store under `C:\Dev\Models\Colibri\OLMoE\` (~4 GB):
```
python c\tools\convert_olmoe_merged.py ...
make olmoe
```

## Running Colibri Models

```powershell
# Run the model as specified by COLI_MODEL
$env:COLI_MODEL = "C:\Dev\Models\Colibri\DeepSeek-V4-Flash"
coli chat --model $env:COLI_MODEL --ram 22
coli serve --model $env:COLI_MODEL --ram 22
coli web --model $env:COLI_MODEL --ram 22
```
`coli serve` / `coli web` expose an OpenAI-compatible API (`http://localhost:<port>/v1`) —
this is the hook point for VS Code AI tooling below.

### Warming Up Colibri

`C:\Dev\Temp\warmup.ps1` is available to warmup colibri. 

It is Claude Desktop generated (Aug 2026) with comments:

"One caveat before you run this:

- I'm(Claude) building -Rounds/-Ngen as the wrapper's own parameters (how many passes, how many prompts per pass) rather than passing them straight through to coli
- I haven't independently verified coli run has native --rounds/--ngen flags of its own, so this drives repetition from the script side, which is guaranteed to work with the coli run --model ... --ram ... "<prompt>" form we already confirmed
- Worth a quick coli run --help on your machine to see if Colibri has a more efficient native batch/warmup mode before relying on this for the full overnight run."

You may wish to tune the PromptPool to tailor caching more suitable to your needs. This is what was recommended:

```powershell
$PromptPool = @(
    "Write a C# function that parses a TCP frame header.",
    "Explain the difference between async/await and Task.Run in C#.",
    "What causes a socket to enter TIME_WAIT state?",
    "Summarize how Modbus TCP framing works.",
    "Write a Python script to resume a truncated file download.",
    "Explain group-scaled int4 quantization in one paragraph.",
    "What is the capital of Australia?",
    "Describe how a mixture-of-experts model routes tokens.",
    "Write a PowerShell function to test if a port is open.",
    "Explain the tradeoffs of RAID1 mirroring vs RAID5.",
    "What's the difference between MSYS2 and WSL for Windows builds?",
    "Write a regex to match an IPv4 address.",
    "Explain what AVX-VNNI instructions accelerate.",
    "Describe a simple state machine for an industrial control loop.",
    "Write a short C function to compute CRC16.",
    "What are common causes of a Windows Smart App Control block?"
)
```

## Warmup (overnight cache priming)

Colibri's expert cache learns from your workload. The bundled `warmup.ps1` runs `coli run` in a loop with diverse prompts to build the `.coli_usage` histogram unattended, so the next real session starts with an accurate hot-expert pin:

```powershell
.\warmup.ps1 -Rounds 1 -Ngen 32 # ~60-90 min, durable progress
```
