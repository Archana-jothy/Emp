# Starts the single-file PHP backend server on http://0.0.0.0:8000
# Usage:
#   cd d:\Emp
#   .\start_backend.ps1

$ErrorActionPreference = 'Stop'

$phpCmd = Get-Command php -ErrorAction SilentlyContinue
if ($phpCmd) {
    $phpExe = $phpCmd.Source
} else {
    $fallback = "C:\Users\archa\AppData\Local\Microsoft\WinGet\Packages\PHP.PHP.8.3_Microsoft.Winget.Source_8wekyb3d8bbwe\php.exe"
    if (Test-Path $fallback) {
        $phpExe = $fallback
    } else {
        Write-Error "php.exe not found. Install PHP 8.3 or add it to PATH."
    }
}

if (-not $env:DB_PORT) {
    $env:DB_PORT = '5433'
}

if (-not $env:DB_PASS) {
    $secure = Read-Host "Enter your PostgreSQL password for user 'postgres'" -AsSecureString
    $ptr = [System.Runtime.InteropServices.Marshal]::SecureStringToBSTR($secure)
    try {
        $env:DB_PASS = [System.Runtime.InteropServices.Marshal]::PtrToStringBSTR($ptr)
    } finally {
        [System.Runtime.InteropServices.Marshal]::ZeroFreeBSTR($ptr)
    }
}

Write-Host ""
Write-Host "Starting PHP backend using: $phpExe" -ForegroundColor Cyan
Write-Host "Health check URL: http://localhost:8000/api.php?action=health" -ForegroundColor Green
Write-Host "Employees URL:    http://localhost:8000/api.php" -ForegroundColor Green
Write-Host "Press Ctrl+C to stop the server." -ForegroundColor DarkGray
Write-Host ""

Set-Location $PSScriptRoot
& $phpExe -S 0.0.0.0:8000 -t backend
