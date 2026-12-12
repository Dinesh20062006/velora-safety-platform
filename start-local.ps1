# ==============================================================================
# VELORA FULL-STACK LOCAL LAUNCHER (No Docker Required)
# Starts: 9 Spring Boot Backend Services + FastAPI ML Service + React Frontend
# ==============================================================================

$ErrorActionPreference = "Stop"
$rootDir = $PSScriptRoot

Write-Host ""
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host "   VELORA LOCAL FULL-STACK LAUNCHER" -ForegroundColor Yellow
Write-Host "==========================================================" -ForegroundColor Cyan
Write-Host ""

$services = @(
    "velora-auth-service",
    "velora-user-service",
    "velora-safety-service",
    "velora-ai-service",
    "velora-notification-service",
    "velora-police-service",
    "velora-admin-service",
    "velora-complient-service",
    "velora-api-gateway"
)

# 1. Build backend JARs sequentially if not already built (prevents .m2 lock errors)
foreach ($svc in $services) {
    $svcDir = Join-Path $rootDir "velora-backend\$svc"
    $jar = Get-ChildItem -Path (Join-Path $svcDir "target") -Filter "*.jar" -ErrorAction SilentlyContinue |
        Where-Object { $_.Name -notlike "*.original" } |
        Select-Object -First 1

    if (-not $jar) {
        Write-Host "Building $svc..." -ForegroundColor Cyan
        Push-Location $svcDir
        mvn package -DskipTests
        if ($LASTEXITCODE -ne 0) {
            Pop-Location
            throw "Maven build failed for $svc"
        }
        Pop-Location
    }
}

# 2. Start all 9 backend services directly via java -jar
foreach ($svc in $services) {
    $svcDir = Join-Path $rootDir "velora-backend\$svc"
    $jar = Get-ChildItem -Path (Join-Path $svcDir "target") -Filter "*.jar" |
        Where-Object { $_.Name -notlike "*.original" } |
        Select-Object -First 1

    Write-Host "Starting $svc..." -ForegroundColor Green
    Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$svcDir'; java -jar '$($jar.FullName)'"
    Start-Sleep -Seconds 2
}

# 3. Start Python FastAPI ML Service (port 8000)
$mlDir = Join-Path $rootDir "velora-ml-service"
$venvPython = Join-Path $rootDir ".venv\Scripts\python.exe"
$pythonCmd = if (Test-Path $venvPython) { $venvPython } else { "python" }

Write-Host "Starting velora-ml-service on http://localhost:8000..." -ForegroundColor Green
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$mlDir'; & '$pythonCmd' -m uvicorn app.main:app --host 0.0.0.0 --port 8000 --reload"

# 4. Start React + Vite Frontend (port 5173)
$frontendDir = Join-Path $rootDir "velora-frontend"
if (-not (Test-Path (Join-Path $frontendDir "node_modules"))) {
    Write-Host "Installing frontend dependencies..." -ForegroundColor Cyan
    Push-Location $frontendDir
    npm install
    Pop-Location
}

Write-Host "Starting velora-frontend on http://localhost:5173..." -ForegroundColor Green
Start-Process powershell -ArgumentList "-NoExit", "-Command", "cd '$frontendDir'; npm run dev"

Write-Host ""
Write-Host "All services launched!" -ForegroundColor Yellow
Write-Host "  Frontend    : http://localhost:5173" -ForegroundColor White
Write-Host "  API Gateway : http://localhost:8080" -ForegroundColor White
Write-Host "  ML Service  : http://localhost:8000/docs" -ForegroundColor White
Write-Host ""
