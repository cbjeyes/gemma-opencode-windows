# ---------------------------------------------------------------------------
# start_server.ps1 - Launch llama-server for Gemma 4 26B-A4B on Windows
#
# Usage:
#   .\start_server.ps1 -Model C:\models\gemma-4-26b-a4b-it-Q4_K_M.gguf
#   .\start_server.ps1 -Model C:\models\model.gguf -Ctx 65536
#   .\start_server.ps1 -Model C:\models\model.gguf -NoKvQuant
# ---------------------------------------------------------------------------

param(
    [Parameter(Mandatory=$true, Position=0)]
    [string]$Model,

    [ValidateRange(1, 65535)]
    [int]$Port = 8080,

    [ValidateRange(1, [int]::MaxValue)]
    [int]$Ctx = 32768,

    [ValidateRange(0, [int]::MaxValue)]
    [int]$GpuLayers = 99,

    [ValidateRange(1, [int]::MaxValue)]
    [int]$Threads = 8,

    [string]$ServerBin = "llama-server",
    [switch]$NoKvQuant
)

$ErrorActionPreference = "Stop"

# -- Validate ---------------------------------------------------------------
if (-not (Test-Path $Model)) {
    Write-Error "Model file not found: $Model"
    exit 1
}

# -- Build command ----------------------------------------------------------
$args_list = @(
    "-m", $Model,
    "--port", $Port,
    "-c", $Ctx,
    "-ngl", $GpuLayers,
    "-t", $Threads,
    "-fa", "on",
    "--host", "127.0.0.1"
)

if (-not $NoKvQuant) {
    $args_list += @("-ctk", "q8_0", "-ctv", "q4_0")
    $kvMode = "q8_0 / q4_0 (quantised)"
} else {
    $kvMode = "f16 (default)"
}

# -- Info ------------------------------------------------------------------
Write-Host ""
Write-Host "===================================================" -ForegroundColor Green
Write-Host "  Gemma Code - llama-server launcher (Windows)"     -ForegroundColor Green
Write-Host "===================================================" -ForegroundColor Green
Write-Host "  Model    : $(Split-Path $Model -Leaf)"
Write-Host "  Port     : $Port"
Write-Host "  Context  : $Ctx tokens"
Write-Host "  GPU      : $GpuLayers layers offloaded"
Write-Host "  Threads  : $Threads"
Write-Host "  KV cache : $kvMode"
Write-Host "===================================================" -ForegroundColor Green
Write-Host ""
Write-Host "Server starting - wait for 'model loaded', then run OpenCode."
Write-Host ""

# -- Launch ----------------------------------------------------------------
& $ServerBin @args_list
