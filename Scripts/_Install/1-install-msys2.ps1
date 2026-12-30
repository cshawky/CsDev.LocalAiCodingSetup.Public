#Requires -Version 5.1
<#
.SYNOPSIS
    Install or update MSYS2 using the supported tools.
.DESCRIPTION
    WinGet is used only for initial installation. Existing MSYS2 installations
    are updated with pacman. Run interactively in an elevated PowerShell console.
    A core update may close MSYS2 processes; rerun this script if interrupted.
#>
[CmdletBinding()]
param()

$bash = 'C:\msys64\usr\bin\bash.exe'
try {
    $identity = [Security.Principal.WindowsIdentity]::GetCurrent()
    $principal = New-Object Security.Principal.WindowsPrincipal($identity)
    if (-not $principal.IsInRole([Security.Principal.WindowsBuiltInRole]::Administrator)) {
        throw 'Run this script in an elevated Windows PowerShell console.'
    }

    if (-not (Test-Path -LiteralPath $bash -PathType Leaf)) {
        Write-Host 'MSYS2 not detected. Installing with WinGet...'
        & winget install --id MSYS2.MSYS2 --exact --source winget --scope machine --accept-package-agreements --accept-source-agreements
        if ($LASTEXITCODE -ne 0) { throw "WinGet installation failed (exit code $LASTEXITCODE)." }
        if (-not (Test-Path -LiteralPath $bash -PathType Leaf)) {
            throw "MSYS2 bash not found at $bash after installation. Check the installation directory."
        }
    }

    Write-Host 'Updating MSYS2 with pacman. Answer its prompts as required.'
    Write-Host 'If a core update closes MSYS2 processes, rerun this script.'
    # A second pass is required after some core updates. A normal no-op pass is harmless.
    foreach ($pass in 1..2) {
        Write-Host "MSYS2 update pass $pass of 2..."
        & $bash -lc 'pacman -Syu'
        $code = $LASTEXITCODE
        if ($code -ne 0) {
            throw "pacman pass $pass ended with exit code $code. If MSYS2 closed for a core update, rerun this script; otherwise inspect the pacman output."
        }
    }
    Write-Host 'MSYS2 update completed.'
    exit 0
}
catch {
    Write-Error $_.Exception.Message
    exit 1
}
