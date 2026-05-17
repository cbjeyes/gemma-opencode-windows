@echo off
REM -------------------------------------------------------------------------
REM start_server.bat - Launch llama-server for Gemma 4 26B-A4B on Windows
REM
REM Usage:
REM   start_server.bat C:\models\gemma-4-26b-a4b-it-Q4_K_M.gguf
REM   start_server.bat C:\models\model.gguf --ctx 65536
REM   start_server.bat C:\models\model.gguf --no-kv-quant
REM
REM Environment overrides:
REM   LLAMA_PORT        Server port          (default: 8080)
REM   LLAMA_CTX         Context size tokens  (default: 32768)
REM   LLAMA_GPU_LAYERS  Layers on GPU        (default: 99)
REM   LLAMA_THREADS     CPU threads          (default: 8)
REM   LLAMA_SERVER_BIN  Path to llama-server (default: llama-server)
REM -------------------------------------------------------------------------

setlocal

REM -- Defaults -------------------------------------------------------------
set "MODEL_PATH=%~1"
if "%LLAMA_PORT%"=="" set "LLAMA_PORT=8080"
if "%LLAMA_CTX%"=="" set "LLAMA_CTX=32768"
if "%LLAMA_GPU_LAYERS%"=="" set "LLAMA_GPU_LAYERS=99"
if "%LLAMA_THREADS%"=="" set "LLAMA_THREADS=8"
if "%LLAMA_SERVER_BIN%"=="" set "LLAMA_SERVER_BIN=llama-server"
set "USE_KV_QUANT=1"

REM -- Parse args -----------------------------------------------------------
if "%MODEL_PATH%"=="" (
    echo Usage: start_server.bat C:\path\to\model.gguf [--ctx N] [--port N] [--no-kv-quant]
    echo.
    echo Options:
    echo   --ctx N           Context size in tokens (default: 32768)
    echo   --port N          Server port (default: 8080)
    echo   --no-kv-quant     Disable KV cache quantisation (uses more VRAM)
    exit /b 1
)

if not exist "%MODEL_PATH%" (
    echo Error: model file not found: "%MODEL_PATH%"
    exit /b 1
)

shift
:parse_loop
if "%~1"=="" goto done_parse
if /i "%~1"=="--ctx" (
    if "%~2"=="" (
        echo Error: Missing value for --ctx
        exit /b 1
    )
    set "LLAMA_CTX=%~2"
    shift & shift
    goto parse_loop
)
if /i "%~1"=="--port" (
    if "%~2"=="" (
        echo Error: Missing value for --port
        exit /b 1
    )
    set "LLAMA_PORT=%~2"
    shift & shift
    goto parse_loop
)
if /i "%~1"=="--no-kv-quant" (
    set "USE_KV_QUANT=0"
    shift
    goto parse_loop
)
echo Error: Unknown option: "%~1"
exit /b 1
:done_parse

REM -- Validate numeric settings before they reach cmd.exe ------------------
call :require_number LLAMA_PORT || exit /b 1
call :require_number LLAMA_CTX || exit /b 1
call :require_number LLAMA_GPU_LAYERS || exit /b 1
call :require_number LLAMA_THREADS || exit /b 1

if "%USE_KV_QUANT%"=="1" (
    set "KV_MODE=q8_0 / q4_0 (quantised - saves VRAM)"
) else (
    set "KV_MODE=f16 (default - higher quality, more VRAM)"
)

REM -- Info -----------------------------------------------------------------
echo.
echo ======================================================
echo   Gemma Code - llama-server launcher (Windows)
echo ======================================================
echo   Model    : %MODEL_PATH%
echo   Port     : %LLAMA_PORT%
echo   Context  : %LLAMA_CTX% tokens
echo   GPU      : %LLAMA_GPU_LAYERS% layers offloaded
echo   Threads  : %LLAMA_THREADS%
echo   KV cache : %KV_MODE%
echo ======================================================
echo.
echo Server starting - wait for 'model loaded', then run OpenCode.
echo.

REM -- Launch ---------------------------------------------------------------
if "%USE_KV_QUANT%"=="1" (
    "%LLAMA_SERVER_BIN%" -m "%MODEL_PATH%" --port %LLAMA_PORT% -c %LLAMA_CTX% -ngl %LLAMA_GPU_LAYERS% -t %LLAMA_THREADS% -fa on --host 127.0.0.1 -ctk q8_0 -ctv q4_0
) else (
    "%LLAMA_SERVER_BIN%" -m "%MODEL_PATH%" --port %LLAMA_PORT% -c %LLAMA_CTX% -ngl %LLAMA_GPU_LAYERS% -t %LLAMA_THREADS% -fa on --host 127.0.0.1
)
exit /b %ERRORLEVEL%

:require_number
call set "_value=%%%~1%%"
if "%_value%"=="" (
    echo Error: %~1 cannot be empty.
    exit /b 1
)
for /f "delims=0123456789" %%A in ("%_value%") do (
    echo Error: %~1 must be a positive integer.
    exit /b 1
)
exit /b 0
