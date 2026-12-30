@echo off
rem Fix-OfficeSharedComputerLicensing.cmd
rem Bare-bones equivalent of Fix-OfficeSharedComputerLicensing.ps1:
rem clears SharedComputerLicensing, then runs a Click-to-Run Quick Repair.
setlocal EnableExtensions

rem --- Elevate (HKLM write and repair need administrator) ----------------------
fltmc >nul 2>&1
if errorlevel 1 (
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

set "KEY=HKLM\SOFTWARE\Microsoft\Office\ClickToRun\Configuration"
set "C2R=%CommonProgramFiles%\Microsoft Shared\ClickToRun\OfficeClickToRun.exe"
if not exist "%C2R%" set "C2R=%ProgramFiles(x86)%\Common Files\Microsoft Shared\ClickToRun\OfficeClickToRun.exe"

if not exist "%C2R%" (
    echo OfficeClickToRun.exe not found. Is Click-to-Run Office installed?
    exit /b 2
)

rem --- Match the installed bitness (fallback: x86) ----------------------------
set "PLATFORM="
for /f "tokens=3" %%a in ('reg query "%KEY%" /v Platform 2^>nul ^| findstr /i "Platform"') do set "PLATFORM=%%a"
if not defined PLATFORM set "PLATFORM=x86"

echo.
echo Disabling Shared Computer Activation...
reg add "%KEY%" /v SharedComputerLicensing /t REG_DWORD /d 0 /f
if errorlevel 1 goto :fail

echo.
echo Running Quick Repair (platform=%PLATFORM%)... close Office first.
"%C2R%" scenario=Repair platform=%PLATFORM% culture=en-us RepairType=QuickRepair
if errorlevel 1 goto :fail

echo.
reg query "%KEY%" /v SharedComputerLicensing
echo.
echo Done. Open Word or Excel, sign in, then check File ^> Account.
exit /b 0

:fail
set "RC=%errorlevel%"
echo.
echo FAILED (error %RC%).
exit /b %RC%
