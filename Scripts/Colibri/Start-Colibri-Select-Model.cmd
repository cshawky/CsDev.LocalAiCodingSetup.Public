@echo off
chcp 65001 >nul
title Colibrì Multi-Model Launcher V2
setlocal ENABLEEXTENSIONS
setlocal ENABLEDELAYEDEXPANSION
SET BASEPATH=%~dp0

REM ============================================================
REM   MENU
REM ============================================================
:menu
    REM Reset defaults
    rem cls
    echo ============================================
    echo    Colibrì Multi-Model Launcher V2
    echo ============================================
    echo  1) GL-5.3 (Claude Code, long context)
    echo  2) GLM-5.2 (general reasoning)
    echo  3) Qwen 3.6 (fast coding)
    echo  4) Qwen 3.8 (fast coding)
    echo  5) DeepSeek V4 Flash (heavy reasoning)
    echo  6) DeepSeek V4 Flash Reap 150B (heavy reasoning)
    echo  7) OLMoE-1B-7B-0125-Instruct (light, fast)
    echo  0) Exit
    echo.
    set /p choice=Select model [0-7]: 
    set /a PORT=8000+choice
    call :common_env
    if "%choice%"=="1" goto glm53
    if "%choice%"=="2" goto glm52
    if "%choice%"=="3" goto qwen36
    if "%choice%"=="4" goto qwen38
    if "%choice%"=="5" goto deepseek0731
    if "%choice%"=="6" goto deepseek0731reap
    if "%choice%"=="7" goto olmoe
    if "%choice%"=="0" goto end
    goto menu

REM ============================================================
REM   COMMON ENVIRONMENT
REM ============================================================
:common_env
    ECHO Setting common environment variables...
    set PIN_GB=25
    REM set PIPE=1
    REM set DIRECT=1
    REM set PIPE_DEPTH=4
    set CACHE_ROUTE=1
    REM set OMP_NUM_THREADS=12
    REM COLI_API_KEY should be set in your environment before running this script
    set COLI_ALLOW_INSECURE_BIND=1
    set COLI_BIND=0.0.0.0
    rem COLI_ALLOWED_HOSTS should be set in your environment before running this script
    REM Claude Code is hungry for context, set high
    set CONTEXT_SIZE=65535
    REM Single user, single agent
    set KV_SLOTS=1
    set COLI_KV_SLOTS=!KV_SLOTS!
    set COLI_DEBUG=2
    set EXTRA_ARGS=
    goto :eof

:show_settings
    ECHO Settings for !MODEL_NAME! are
    echo    PIPE                 = !PIPE!
    echo    DIRECT               = !DIRECT!
    echo    PIPE_DEPTH           = !PIPE_DEPTH!
    echo    CACHE_ROUTE          = !CACHE_ROUTE!
    echo    OMP_NUM_THREADS      = !OMP_NUM_THREADS!
    echo    MKL_NUM_THREADS      = !MKL_NUM_THREADS!
    echo    OPENBLAS_NUM_THREADS = !OPENBLAS_NUM_THREADS!
    echo    OMP_DYNAMIC          = !OMP_DYNAMIC!
    echo    OMP_PROC_BIND        = !OMP_PROC_BIND!
    echo    KMP_AFFINITY         = !KMP_AFFINITY!
    echo    KMP_BLOCKTIME        = !KMP_BLOCKTIME!
    echo    OMP_WAIT_POLICY      = !OMP_WAIT_POLICY!
    echo    GLM_MAXT             = !GLM_MAXT!
    echo    COLI_API_KEY         = !COLI_API_KEY!
    echo    COLI_ALLOWED_HOSTS   = !COLI_ALLOWED_HOSTS!
    echo    COLI_BIND            = !COLI_BIND!
    echo    CONTEXT_SIZE         = !CONTEXT_SIZE!
    echo    COLI_KV_SLOTS        = !COLI_KV_SLOTS!
    echo    PRIMARY_MODEL        = !PRIMARY_MODEL!
    echo    COLI_MODEL_MIRROR    = !COLI_MODEL_MIRROR!
    echo    RAM_AMOUNT           = !RAM_AMOUNT!
    echo    PORT                 = !PORT!
    echo    COLI_DEBUG           = !COLI_DEBUG!
    echo    EXTRA_ARGS           = !EXTRA_ARGS!
    echo    LOGFILE              = !LOGFILE!
    echo.
    echo To stop the model, just close this window. All output will be logged to file.
    echo.
    goto :eof
REM ============================================================
REM   STANDARD MODEL LAUNCH FUNCTION
REM   ARG1 = model folder name (e.g., GLM-5.3-colibri-int4-g64)
REM   ARG2 = RAM amount
REM   ARG3 = Port
REM ============================================================
:launch_model
    echo Setting model specific parameters...

    set MODEL_NAME=%1
    set RAM_AMOUNT=%2
    set PORT=%3

    title !MODEL_NAME!

    set LOGFILE=C:\Dev\Temp\Logs\coli-!MODEL_NAME!.log

    set PRIMARY_MODEL=D:\Dev\Models\HuggingFace\!MODEL_NAME!
    set MIRROR_MODEL=E:\Dev\Models\HuggingFace\!MODEL_NAME!

    echo Checking model paths...

    if not exist "!PRIMARY_MODEL!" (
        echo ERROR: Primary model path does not exist.
        echo         !PRIMARY_MODEL!
        goto end
    )
    echo Primary: !PRIMARY_MODEL!

    if exist "!MIRROR_MODEL!" (
        set COLI_MODEL_MIRROR=!MIRROR_MODEL!
        echo Mirror : !MIRROR_MODEL!
    ) ELSE (
        echo WARNING: Mirror model path does not exist.
        set COLI_MODEL_MIRROR=
    )
    echo.

    call :show_settings
    echo Pushing API Key to the clipboard
    echo !COLI_API_KEY! | clip
    echo API Key has been copied to the clipboard
    echo Starting web interface for !MODEL_NAME! at http://localhost:!PORT!
    start /min msedge.exe "http://localhost:!PORT!/v1"
    REM powershell -NoProfile -Command "$null = (New-Object -ComObject WScript.Shell).AppActivate(([System.Diagnostics.Process]::GetCurrentProcess().Parent.Id))"
    echo Clearing old log file !LOGFILE!...
    if not exist "C:\Dev\Temp\Logs" mkdir "C:\Dev\Temp\Logs"
    echo Opening log file !LOGFILE!...
    call :show_settings > "!LOGFILE!"
    echo coli.cmd serve --model !PRIMARY_MODEL! --ram !RAM_AMOUNT! --ctx !CONTEXT_SIZE! --port !PORT! --host !COLI_BIND! !EXTRA_ARGS! >> "!LOGFILE!"
    echo Launching !MODEL_NAME!...
    echo.
    REM TIMEOUT /T 2 > NUL
    start "" "!LOGFILE!"
    REM TIMEOUT /T 2 > NUL
    echo call coli.cmd serve --model !PRIMARY_MODEL! --ram !RAM_AMOUNT! --ctx !CONTEXT_SIZE! --port !PORT! --host !COLI_BIND! !EXTRA_ARGS! >> "!LOGFILE!"
    call coli.cmd serve --model !PRIMARY_MODEL! --ram !RAM_AMOUNT! --ctx !CONTEXT_SIZE! --port !PORT! --host !COLI_BIND! !EXTRA_ARGS! >> "!LOGFILE!" 2>&1
    echo The model !MODEL_NAME! has shut down.
    goto :eof

REM ============================================================
REM   MODEL DEFINITIONS (CALL STANDARD FUNCTION)
REM ============================================================
:glm53
    REM Last tuned 1 Oct 2026 on Dell Slim Pro 128GB
    REM GLM‑5.3 needs GLM_MAXT
    set GLM_MAXT=6
    set PIPE=1
    set DIRECT=1
    set PIPE_DEPTH=4
    set CACHE_ROUTE=1
    set OMP_NUM_THREADS=14    
    call :launch_model GLM-5.3-colibri-int4-g64 110 !PORT!
    goto menu

:glm52
    call :launch_model GLM-5.2-colibri-int4-g64 100 !PORT!
    goto menu

:qwen36
    set OMP_NUM_THREADS=13
    set MKL_NUM_THREADS=!OMP_NUM_THREADS!
    set OPENBLAS_NUM_THREADS=!OMP_NUM_THREADS!
    set OMP_DYNAMIC=false
    set OMP_PROC_BIND=spread
    set KMP_AFFINITY=granularity=fine,compact,1
    set KMP_BLOCKTIME=1
    set OMP_WAIT_POLICY=active
    call :launch_model qwen36-35b-a3b-colibri-i4-gs64 100 !PORT!
    goto menu

:qwen38
    set OMP_NUM_THREADS=12
     set MKL_NUM_THREADS=!OMP_NUM_THREADS!
     set OPENBLAS_NUM_THREADS=!OMP_NUM_THREADS!
     set OMP_DYNAMIC=false
     set OMP_PROC_BIND=spread
     set KMP_AFFINITY=granularity=fine,compact,1
    set KMP_BLOCKTIME=1
    set OMP_WAIT_POLICY=active
    REM set COLI_DENSE_BITS=4
    set COLI_DENSE_IDOT=1
    set QWEN_EXPERT_ACT=i8
    set CAP_RAISE=1
    set CAP=492
    set PROF=1
    set DRAFT=4
    set PIPE_DEPTH=4
    set CACHE_ROUTE=1
    set COLI_TIMERS=1
    set EXTRA_ARGS=--cap !CAP!
    call :launch_model Qwen3.8-Flash-Next-FP8 115 !PORT!
    goto menu

:deepseek0731
    call :launch_model DeepSeek-V4-Flash-0731 110 !PORT!
    goto menu

:deepseek0731reap
    set CONTEXT_SIZE=8192
    set OMP_NUM_THREADS=16
    set MKL_NUM_THREADS=%OMP_NUM_THREADS%
    set OPENBLAS_NUM_THREADS=%OMP_NUM_THREADS%
    set OMP_DYNAMIC=false
    set PIPE_DEPTH=6
    set KMP_AFFINITY=granularity=fine,compact,1
    set KMP_BLOCKTIME=1
    set OMP_WAIT_POLICY=active
    set DEGRADE_TAU=0.02
    set GLM_MAXT=8
    call :launch_model DeepSeek-V4-Flash-0731-reap-150b 110 !PORT!
    goto menu


:olmoe
    REM Last tuned 1 Oct 2026 on Dell Slim Pro 128GB
    set CONTEXT_SIZE=4096
    set PIPE_DEPTH=2
    set OMP_NUM_THREADS=14
    set MKL_NUM_THREADS=!OMP_NUM_THREADS!
    set OPENBLAS_NUM_THREADS=14
    set OMP_DYNAMIC=false
    set OMP_PROC_BIND=spread
    set KMP_AFFINITY=granularity=fine,compact,1
    set KMP_BLOCKTIME=1
    set OMP_WAIT_POLICY=active
    set COLI_KV_SLOTS=1
    call :launch_model OLMoE-1B-7B-0125-Instruct 0 !PORT!
    goto menu

:end
    echo.
    echo Exited Colibri. Done.
    TIMEOUT /T 10 > NUL
