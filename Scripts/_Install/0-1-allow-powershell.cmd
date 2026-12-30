@echo off
setlocal
rem Permanently allow local unsigned PowerShell scripts (RemoteSigned).
rem 1. CurrentUser scope (no admin) for Windows PowerShell 5.1 and pwsh 7+.
rem 2. If a MachinePolicy/UserPolicy (Group Policy registry) value overrides it, set it to RemoteSigned
rem    (MachinePolicy needs admin; the script self-elevates).
rem Do not pass -ExecutionPolicy to powershell here; it sets Process scope and masks the result.

set "POLICY=RemoteSigned"
set "PKEY=SOFTWARE\Policies\Microsoft\Windows\PowerShell"

echo [INFO] Policies before:
powershell -NoProfile -Command "Get-ExecutionPolicy -List | Format-Table -AutoSize"

rem ---- CurrentUser (Windows PowerShell) ----
for /f "delims=" %%P in ('powershell -NoProfile -Command "Get-ExecutionPolicy -Scope CurrentUser"') do set "CURRENT=%%P"
if /i "%CURRENT%"=="%POLICY%" (
    echo [INFO] Windows PowerShell CurrentUser policy already %POLICY%.
) else (
    echo [INFO] Setting Windows PowerShell CurrentUser policy to %POLICY% ...
    powershell -NoProfile -Command "Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy %POLICY% -Force"
    if errorlevel 1 (
        echo [ERROR] Failed to set CurrentUser policy for Windows PowerShell.
        goto :end
    )
)

rem ---- CurrentUser (pwsh 7+) ----
where pwsh >nul 2>&1
if errorlevel 1 (
    echo [INFO] pwsh not found; skipping PowerShell 7.
) else (
    for /f "delims=" %%P in ('pwsh -NoProfile -Command "Get-ExecutionPolicy -Scope CurrentUser"') do set "CURRENT7=%%P"
    if /i "%CURRENT7%"=="%POLICY%" (
        echo [INFO] pwsh CurrentUser policy already %POLICY%.
    ) else (
        echo [INFO] Setting pwsh CurrentUser policy to %POLICY% ...
        pwsh -NoProfile -Command "Set-ExecutionPolicy -Scope CurrentUser -ExecutionPolicy %POLICY% -Force"
        if errorlevel 1 echo [WARN] Failed to set pwsh CurrentUser policy.
    )
)

rem ---- UserPolicy (HKCU, no admin) ----
for /f "delims=" %%P in ('powershell -NoProfile -Command "Get-ExecutionPolicy -Scope UserPolicy"') do set "UP=%%P"
if /i "%UP%"=="Undefined" goto :machine
if /i "%UP%"=="%POLICY%" goto :machine
echo [INFO] UserPolicy is %UP%; setting to %POLICY% ...
reg add "HKCU\%PKEY%" /v EnableScripts /t REG_DWORD /d 1 /f >nul
reg add "HKCU\%PKEY%" /v ExecutionPolicy /t REG_SZ /d %POLICY% /f >nul
if errorlevel 1 echo [WARN] Failed to set UserPolicy.

rem ---- MachinePolicy (HKLM, admin) ----
:machine
for /f "delims=" %%P in ('powershell -NoProfile -Command "Get-ExecutionPolicy -Scope MachinePolicy"') do set "MP=%%P"
if /i "%MP%"=="Undefined" goto :verify
if /i "%MP%"=="%POLICY%" goto :verify
echo [INFO] MachinePolicy is %MP%; needs admin to set %POLICY%.
net session >nul 2>&1
if errorlevel 1 (
    echo [INFO] Requesting elevation ...
    powershell -NoProfile -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    goto :end
)
echo [INFO] Setting MachinePolicy to %POLICY% ...
reg add "HKLM\%PKEY%" /v EnableScripts /t REG_DWORD /d 1 /f >nul
reg add "HKLM\%PKEY%" /v ExecutionPolicy /t REG_SZ /d %POLICY% /f >nul
if errorlevel 1 (
    echo [ERROR] Failed to set MachinePolicy.
    goto :end
)

:verify
echo [INFO] Policies after:
powershell -NoProfile -Command "Get-ExecutionPolicy -List | Format-Table -AutoSize"
echo [INFO] If MachinePolicy is still set to something else, a domain GPO is re-applying it.

:end
echo.
pause
endlocal
exit /b 0
