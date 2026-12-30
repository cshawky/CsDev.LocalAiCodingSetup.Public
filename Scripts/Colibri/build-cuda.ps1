# build-cuda.ps1 — CUDA tier build (Dell Latitude 5450 / RTX 2050 ONLY — skip on Z370)
# Must be run from "x64 Native Tools Command Prompt for VS 2022" (or a pwsh
# session launched from it) — plain PowerShell fails the cl.exe check.
# Usage (from that prompt): pwsh -ExecutionPolicy Bypass -File C:\Dev\Temp\build-cuda.ps1
#
# Assumes Colibri is cloned to C:\Dev\Colibri\repo
#
# One thing worth double-checking before you run build-cuda.ps1: I haven't independently verified the 
# exact cuda-dll/CUDA_DLL=1 make targets against Colibri's current Makefile — worth a quick make help 
# or a look at the Makefile itself on the Dell before trusting those target names blind, 
# in case the CUDA build path has changed since I last checked the docs.
#

$ErrorActionPreference = "Stop"

$RepoDir = "C:\Dev\Colibri\repo"
$BinDir  = "C:\Dev\Colibri\bin"
$CDir    = Join-Path $RepoDir "c"

# Guard: refuse to run without the VS native tools environment loaded
if (-not $env:VCToolsInstallDir) {
    Write-Error "cl.exe not found on PATH. Launch this script from the 'x64 Native Tools Command Prompt for VS 2022', not plain PowerShell."
    exit 1
}

if (-not (Test-Path $RepoDir)) {
    Write-Error "Colibri repo not found at $RepoDir. Run build-cpu.ps1 first."
    exit 1
}

Push-Location $CDir
try {
    Write-Host "Building CUDA DLL for RTX 2050 (sm_86 / Ampere)..."
    make cuda-dll CUDA_ARCH=sm_86

    Write-Host "Relinking glm.exe with CUDA support..."
    make glm.exe CUDA_DLL=1 ARCH=native

    Write-Host "Relinking deepseek-v4 with CUDA support..."
    make deepseek-v4 CUDA_DLL=1 ARCH=native
}
finally {
    Pop-Location
}

Write-Host "Copying CUDA-enabled binaries to $BinDir ..."
Copy-Item "$CDir\glm.exe"         $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$CDir\deepseek-v4.exe" $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$CDir\*.dll"           $BinDir -Force -ErrorAction SilentlyContinue

Write-Host "CUDA build complete. Binaries in $BinDir"
Write-Host "Remember to set CUDA_EXPERT_GB=4 and CUDA_ARCH=sm_86 (see env\latitude5450.env.ps1)."