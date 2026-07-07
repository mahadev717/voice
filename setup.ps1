$servicesDir = "F:\services"
$pgZipPath = "$servicesDir\postgresql.zip"
$redisZipPath = "$servicesDir\redis.zip"
$pgDestDir = "$servicesDir\postgresql"
$redisDestDir = "$servicesDir\redis"

# 1. Create directories
if (!(Test-Path $servicesDir)) {
    New-Item -Path $servicesDir -ItemType Directory | Out-Null
}

# 2. Download PostgreSQL
if (!(Test-Path $pgZipPath) -and !(Test-Path "$pgDestDir\bin\initdb.exe")) {
    Write-Host "Downloading PostgreSQL 16.14 zip..."
    Invoke-WebRequest -Uri "https://sbp.enterprisedb.com/getfile.jsp?fileid=1260308" -OutFile $pgZipPath
}

# 3. Download Redis
if (!(Test-Path $redisZipPath) -and !(Test-Path "$redisDestDir\redis-server.exe")) {
    Write-Host "Downloading Redis 5.0.14.1 zip..."
    Invoke-WebRequest -Uri "https://github.com/tporadowski/redis/releases/download/v5.0.14.1/Redis-x64-5.0.14.1.zip" -OutFile $redisZipPath
}

# 4. Extract PostgreSQL
if ((Test-Path $pgZipPath) -and !(Test-Path "$pgDestDir\bin\initdb.exe")) {
    Write-Host "Extracting PostgreSQL..."
    Expand-Archive -Path $pgZipPath -DestinationPath $servicesDir -Force
    if (Test-Path "$servicesDir\pgsql") {
        Rename-Item -Path "$servicesDir\pgsql" -NewName "postgresql"
    }
}

# 5. Extract Redis
if ((Test-Path $redisZipPath) -and !(Test-Path "$redisDestDir\redis-server.exe")) {
    Write-Host "Extracting Redis..."
    Expand-Archive -Path $redisZipPath -DestinationPath $redisDestDir -Force
}

# 6. Initialize PostgreSQL database
$pgDataDir = "$pgDestDir\data"
if (!(Test-Path $pgDataDir)) {
    Write-Host "Initializing PostgreSQL database..."
    & "$pgDestDir\bin\initdb.exe" -D $pgDataDir -U postgres --auth-local=trust --auth-host=trust
}

# 7. Start PostgreSQL
Write-Host "Starting PostgreSQL..."
& "$pgDestDir\bin\pg_ctl.exe" -D $pgDataDir -l "$pgDestDir\pg.log" start
Start-Sleep -Seconds 3

# 8. Create database callmatrix
Write-Host "Creating callmatrix database..."
& "$pgDestDir\bin\createdb.exe" -U postgres -h localhost -p 5432 callmatrix 2>$null

# 9. Start Redis in background
Write-Host "Starting Redis..."
# Check if Redis is already running on port 6379
$redisConn = Get-NetTCPConnection -LocalPort 6379 -ErrorAction SilentlyContinue
if (!$redisConn) {
    Start-Process -FilePath "$redisDestDir\redis-server.exe" -NoNewWindow -PassThru | Out-Null
} else {
    Write-Host "Redis is already running."
}

# 10. Setup .env files
# Backend
$backendDir = "f:\VOICE AGENT\Call-Matrix-Backend--main\Call-Matrix-Backend--main"
$backendEnv = "$backendDir\.env"
if (!(Test-Path $backendEnv)) {
    Write-Host "Creating backend .env..."
    Copy-Item "$backendDir\.env.example" $backendEnv
    
    $content = Get-Content $backendEnv
    $content = $content -replace "DATABASE_URL=.*", "DATABASE_URL=postgresql://postgres@localhost:5432/callmatrix"
    $content = $content -replace "REDIS_URL=.*", "REDIS_URL=redis://localhost:6379"
    $content = $content -replace "JWT_SECRET=.*", "JWT_SECRET=this-is-a-long-and-super-secure-key-32-chars-long"
    $content = $content -replace "HOST=.*", "HOST=localhost"
    $content | Set-Content $backendEnv
}

# Frontend
$frontendDir = "f:\VOICE AGENT\call-matrix-frontend-main\call-matrix-frontend-main"
$frontendEnv = "$frontendDir\.env"
if (!(Test-Path $frontendEnv)) {
    Write-Host "Creating frontend .env..."
    Copy-Item "$frontendDir\.env.example" $frontendEnv
}

Write-Host "Setup complete!"
