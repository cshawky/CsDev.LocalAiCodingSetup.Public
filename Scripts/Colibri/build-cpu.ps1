# build-cpu.ps1 — CPU-only Colibri build (run on any machine, incl. Z370)
# Usage: powershell -ExecutionPolicy Bypass -File C:\Dev\Temp\build-cpu.ps1
#
# Assumes Colibri is cloned to C:\Dev\Colibri\repo
#

$ErrorActionPreference = "Stop"

$RepoDir = "C:\Dev\Colibri\repo"
$BinDir  = "C:\Dev\Colibri\bin"
$CDir    = Join-Path $RepoDir "c"

if (-not (Test-Path $RepoDir)) {
    Write-Host "Cloning Colibri..."
    git clone https://github.com/JustVugg/colibri $RepoDir
}

if (-not (Test-Path $BinDir)) {
    New-Item -ItemType Directory -Path $BinDir | Out-Null
}

# Must run inside an MSYS2 MinGW64 shell for gcc/make to resolve.
# This script assumes it's launched FROM that shell (bash), or that
# MSYS2's mingw64\bin is on PATH. If not, launch via:
#   C:\msys64\msys2_shell.cmd -mingw64 -defterm -no-start -c "pwsh C:\Dev\Temp\build-cpu.ps1"

Push-Location $CDir
try {
    Write-Host "Building glm.exe (ARCH=native for AVX-VNNI)..."
    make glm.exe ARCH=native

    Write-Host "Building deepseek-v4..."
    make deepseek-v4

    Write-Host "Building olmoe..."
    make olmoe

    Write-Host "Building iobench.exe (NVMe throughput check)..."
    make iobench.exe
}
finally {
    Pop-Location
}

Write-Host "Copying binaries to $BinDir ..."
Copy-Item "$CDir\glm.exe"        $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$CDir\deepseek-v4.exe" $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$CDir\olmoe.exe"      $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$CDir\iobench.exe"    $BinDir -Force -ErrorAction SilentlyContinue
Copy-Item "$RepoDir\coli"        $BinDir -Force -ErrorAction SilentlyContinue

Write-Host "CPU build complete. Binaries in $BinDir"
Write-Host "Run 'iobench.exe' now to benchmark NVMe before downloading large models."