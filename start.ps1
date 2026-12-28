<#
.SYNOPSIS
  Starts DocAnalyzer: FastAPI backend (port 8000), Next.js frontend (port 3000)
  and the Graphify graph viewer (port 8765), then opens the app in the browser.

.EXAMPLE
  powershell -ExecutionPolicy Bypass -File .\start.ps1
#>

$ErrorActionPreference = "Stop"

$Root        = $PSScriptRoot
$BackendDir  = Join-Path $Root "backend"
$FrontendDir = Join-Path $Root "frontend"
$GraphDir    = Join-Path $Root "graphify-out"
$VenvPython  = Join-Path $BackendDir ".venv\Scripts\python.exe"
$NodeModules = Join-Path $FrontendDir "node_modules"

$BackendUrl  = "http://127.0.0.1:8000"
$FrontendUrl = "http://localhost:3000"
$GraphUrl    = "http://127.0.0.1:8765/graph.html"

function Write-Step($text) { Write-Host "==> $text" -ForegroundColor Cyan }

# 1. Refresh PATH so newly installed Node/Python are found without restarting the terminal.
$env:Path = [Environment]::GetEnvironmentVariable("Path", "Machine") + ";" +
            [Environment]::GetEnvironmentVariable("Path", "User")

# 2. Check that setup has been done.
$missing = @()
if (-not (Test-Path $VenvPython)) {
    $missing += "Backend virtual environment is missing. Run:`n" +
                "    cd backend`n" +
                "    python -m venv .venv`n" +
                "    .venv\Scripts\activate`n" +
                "    pip install -r requirements.txt"
}
if (-not (Test-Path $NodeModules)) {
    $missing += "Frontend dependencies are missing. Run:`n" +
                "    cd frontend`n" +
                "    npm install"
}
if (-not (Get-Command npm -ErrorAction SilentlyContinue)) {
    $missing += "npm was not found. Install Node.js 18+ from https://nodejs.org and run this script again."
}
if (-not (Test-Path (Join-Path $Root ".env")) -and -not (Test-Path (Join-Path $BackendDir ".env"))) {
    $missing += "No .env file found. Copy backend\.env.example to backend\.env and set GROQ_API_KEY."
}
if ($missing.Count -gt 0) {
    Write-Host "DocAnalyzer cannot start yet:" -ForegroundColor Red
    $missing | ForEach-Object { Write-Host "`n$_" -ForegroundColor Yellow }
    exit 1
}

# 3. Free ports held by stale processes from an earlier run.
function Stop-Port([int]$Port) {
    $pids = Get-NetTCPConnection -LocalPort $Port -State Listen -ErrorAction SilentlyContinue |
            Select-Object -ExpandProperty OwningProcess -Unique
    foreach ($procId in $pids) {
        if ($procId -and $procId -ne 0) {
            Write-Host "    Port $Port is busy; stopping process $procId." -ForegroundColor DarkYellow
            Stop-Process -Id $procId -Force -ErrorAction SilentlyContinue
        }
    }
}
Write-Step "Freeing ports 8000, 3000 and 8765 if needed"
Stop-Port 8000
Stop-Port 3000
Stop-Port 8765
Start-Sleep -Seconds 1

# 4. Launch each server in its own window so logs stay visible.
function Start-ServerWindow([string]$Title, [string]$WorkDir, [string]$Command) {
    $inner = "`$Host.UI.RawUI.WindowTitle = '$Title'; Set-Location '$WorkDir'; $Command"
    Start-Process powershell -ArgumentList "-NoExit", "-NoProfile", "-Command", $inner | Out-Null
}

Write-Step "Starting backend on $BackendUrl"
Start-ServerWindow "DocAnalyzer backend" $BackendDir "& '$VenvPython' -m uvicorn main:app --host 127.0.0.1 --port 8000"

Write-Step "Starting frontend on $FrontendUrl"
Start-ServerWindow "DocAnalyzer frontend" $FrontendDir "npm run dev"

$graphStarted = $false
if (Test-Path (Join-Path $GraphDir "graph.html")) {
    Write-Step "Starting graph viewer on $GraphUrl"
    Start-ServerWindow "DocAnalyzer graph" $GraphDir "& '$VenvPython' -m http.server 8765 --bind 127.0.0.1"
    $graphStarted = $true
}

# 5. Wait until the backend and frontend answer.
function Wait-ForUrl([string]$Url, [int]$TimeoutSeconds) {
    $deadline = (Get-Date).AddSeconds($TimeoutSeconds)
    while ((Get-Date) -lt $deadline) {
        try {
            $resp = Invoke-WebRequest -UseBasicParsing -Uri $Url -TimeoutSec 5
            if ($resp.StatusCode -ge 200 -and $resp.StatusCode -lt 400) { return $true }
        } catch {
            Start-Sleep -Seconds 2
        }
    }
    return $false
}

Write-Step "Waiting for the backend (up to 90 s)"
$backendOk = Wait-ForUrl "$BackendUrl/api/health" 90
Write-Step "Waiting for the frontend (up to 180 s; the first start compiles the app)"
$frontendOk = Wait-ForUrl $FrontendUrl 180

Write-Host ""
if ($backendOk)  { Write-Host "Backend:  OK   $BackendUrl/docs" -ForegroundColor Green }
else             { Write-Host "Backend:  did not respond. Check the 'DocAnalyzer backend' window for errors." -ForegroundColor Red }
if ($frontendOk) { Write-Host "Frontend: OK   $FrontendUrl" -ForegroundColor Green }
else             { Write-Host "Frontend: did not respond. Check the 'DocAnalyzer frontend' window for errors." -ForegroundColor Red }
if ($graphStarted) { Write-Host "Graph:         $GraphUrl" -ForegroundColor Green }

if ($frontendOk) {
    Start-Process $FrontendUrl
}
if (-not ($backendOk -and $frontendOk)) { exit 1 }
