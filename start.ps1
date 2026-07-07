$servicesDir = "F:\services"
$pgDestDir = "$servicesDir\postgresql"
$redisDestDir = "$servicesDir\redis"
$pgDataDir = "$pgDestDir\data"

# 1. Start PostgreSQL if not already running
Write-Host "Verifying PostgreSQL..."
$pgConn = Get-NetTCPConnection -LocalPort 5432 -ErrorAction SilentlyContinue
if (!$pgConn) {
    Write-Host "PostgreSQL is not running. Starting it..."
    & "$pgDestDir\bin\pg_ctl.exe" -D $pgDataDir -l "$pgDestDir\pg.log" start
    Start-Sleep -Seconds 2
} else {
    Write-Host "PostgreSQL is already running."
}

# 2. Start Redis if not already running
Write-Host "Verifying Redis..."
$redisConn = Get-NetTCPConnection -LocalPort 6379 -ErrorAction SilentlyContinue
if (!$redisConn) {
    Write-Host "Redis is not running. Starting it..."
    Start-Process -FilePath "$redisDestDir\redis-server.exe" -NoNewWindow -PassThru | Out-Null
} else {
    Write-Host "Redis is already running."
}

# 3. Start Backend
Write-Host "Starting Backend..."
$backendDir = "f:\VOICE AGENT\Call-Matrix-Backend--main\Call-Matrix-Backend--main"
Start-Process -FilePath "npm.cmd" -ArgumentList "run dev" -WorkingDirectory $backendDir -NoNewWindow -PassThru | Out-Null

# 4. Start Frontend
Write-Host "Starting Frontend..."
$frontendDir = "f:\VOICE AGENT\call-matrix-frontend-main\call-matrix-frontend-main"
Start-Process -FilePath "npm.cmd" -ArgumentList "run dev" -WorkingDirectory $frontendDir -NoNewWindow -PassThru | Out-Null

Write-Host "Services launched! Access the app at http://localhost:5173"
