@echo off
rem ============================================================================
rem  Quick setup for the CsDev environment (default C:\Dev).
rem  Installs PowerShell and Git, clones _Config, then runs 0-2-install-all.ps1.
SET VERSION=1.1.0
SET AUTHOR=CShawky
SET UPDATED=2026-12-27
rem ============================================================================
setlocal
rem Change the drive if need be. Changing the path is not recommended.
SET "CSDEV_DRV=C:"
SET "CSDEV_BASE=%CSDEV_DRV%\Dev"
SET "CSDEV_CONF=%CSDEV_BASE%\_Config"
SET "CSDEV_SCRIPTS=%CSDEV_CONF%\Scripts"

winget install --id Microsoft.PowerShell --exact --source winget --scope machine --installer-type wix
winget install --id Git.Git --exact --source winget --scope machine
rem A new Git install is not on this session's PATH yet
SET "PATH=%PATH%;%ProgramFiles%\Git\cmd"

if not exist "%CSDEV_CONF%\.git" git clone https://github.com/cshawky/CsDev.LocalAiCodingSetup.Public.git "%CSDEV_CONF%"
cd /d "%CSDEV_SCRIPTS%\_Install" || goto :fail
CALL 0-1-allow-powershell.cmd
powershell -NoProfile -ExecutionPolicy Bypass -File "%CSDEV_SCRIPTS%\_Install\0-2-install-all.ps1"
if errorlevel 1 goto :fail
PAUSE
exit /b 0

:fail
echo [ERROR] Setup did not complete.
PAUSE
exit /b 1
