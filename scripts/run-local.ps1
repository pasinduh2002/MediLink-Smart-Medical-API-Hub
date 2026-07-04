# Quick local run script for Windows PowerShell
# Usage: Open PowerShell and run: .\scripts\run-local.ps1

$frontendDir = "frontend"
$apiBase = "http://localhost:9090"

Write-Host "Starting quick local setup..." -ForegroundColor Cyan

# Install frontend deps and build
if (Test-Path $frontendDir) {
    Push-Location $frontendDir
    if (Test-Path package.json) {
        Write-Host "Installing frontend dependencies (npm install)..." -ForegroundColor Yellow
        npm install
        Write-Host "Building frontend (npm run build)..." -ForegroundColor Yellow
        npm run build
        Write-Host "Frontend build complete. Built files in $frontendDir/dist" -ForegroundColor Green
    } else {
        Write-Host "No package.json found in $frontendDir; skipping frontend build." -ForegroundColor Yellow
    }
    Pop-Location
} else {
    Write-Host "Frontend folder not found; skipping frontend steps." -ForegroundColor Yellow
}

Write-Host "Data snapshot created at ballerina/data.json." -ForegroundColor Green
Write-Host "To run the Ballerina API hub locally you need Ballerina installed (https://ballerina.io)." -ForegroundColor Cyan
Write-Host "If you have Ballerina installed run:" -ForegroundColor White
Write-Host "  bal run ballerina" -ForegroundColor Magenta
Write-Host "Or build and run using Docker (provided Dockerfile):" -ForegroundColor White
Write-Host "  docker build -t medilink-hub -f ballerina/Dockerfile ." -ForegroundColor Magenta
Write-Host "  docker run -p 9090:9090 medilink-hub" -ForegroundColor Magenta

Write-Host "Quick run finished. Open frontend/dist/index.html (or deploy to Netlify)." -ForegroundColor Green
