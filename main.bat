@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Xtreme1 v0.9.3 SOP Installer ^& Runner

set "BASE_DIR=C:\Xtreme1"
set "APP_DIR=%BASE_DIR%\xtreme1-v0.9.3"
set "ZIP_PATH=%BASE_DIR%\xtreme1-v0.9.3.zip"
set "DOWNLOAD_URL=https://github.com/xtreme1-io/xtreme1/releases/download/v0.9.3/xtreme1-v0.9.3.zip"
set "APP_URL=http://localhost:8190"

echo ========================================================
echo   Xtreme1 v0.9.3 SOP Setup ^& Runner
echo   Target Directory: %APP_DIR%
echo ========================================================
echo.

if not exist "%BASE_DIR%" (
    echo [1/6] Creating %BASE_DIR%...
    mkdir "%BASE_DIR%" >nul 2>&1 || (echo [ERROR] Cannot create %BASE_DIR%. & pause & exit /b 1)
) else (
    echo [1/6] Directory %BASE_DIR% exists.
)

echo [2/6] Verifying Docker CLI and daemon...
where docker >nul 2>&1
if errorlevel 1 (
    if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" (
        set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
    ) else if exist "%LocalAppData%\Programs\Docker\Docker\resources\bin\docker.exe" (
        set "PATH=%LocalAppData%\Programs\Docker\Docker\resources\bin;%PATH%"
    )
)

where docker >nul 2>&1
if errorlevel 1 (
    echo [ERROR] docker.exe not found. Install Docker Desktop and open a new Command Prompt.
    pause
    exit /b 1
)

docker info >nul 2>&1
if errorlevel 1 (
    echo [WARN] Docker daemon not running. Launching Docker Desktop...
    if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    set /a WAIT_COUNT=0
    :WAIT_DOCKER
    timeout /t 5 /nobreak >nul
    docker info >nul 2>&1
    if not errorlevel 1 goto DOCKER_READY
    set /a WAIT_COUNT+=1
    echo   Waiting for Docker daemon... (!WAIT_COUNT!/24)
    if !WAIT_COUNT! lss 24 goto WAIT_DOCKER
    echo [ERROR] Docker daemon did not start within timeout.
    pause
    exit /b 1
)

:DOCKER_READY
docker compose version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'docker compose' plugin missing. Update Docker Desktop.
    pause
    exit /b 1
)

echo [3/6] Checking Xtreme1 v0.9.3 package...
if not exist "%APP_DIR%\docker-compose.yml" (
    if not exist "%ZIP_PATH%" (
        echo   Downloading %DOWNLOAD_URL%...
        curl -fSL --retry 3 --retry-delay 2 "%DOWNLOAD_URL%" -o "%ZIP_PATH%"
        if errorlevel 1 (
            powershell -NoProfile -ExecutionPolicy Bypass -Command ^
                "$ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%ZIP_PATH%'"
            if errorlevel 1 (echo [ERROR] Download failed. & pause & exit /b 1)
        )
    )

    echo [4/6] Extracting archive to %APP_DIR%...
    if not exist "%APP_DIR%" mkdir "%APP_DIR%" >nul 2>&1
    tar -xf "%ZIP_PATH%" -C "%APP_DIR%" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -ExecutionPolicy Bypass -Command ^
            "Expand-Archive -Path '%ZIP_PATH%' -DestinationPath '%APP_DIR%' -Force"
        if errorlevel 1 (echo [ERROR] Extraction failed. & pause & exit /b 1)
    )

    if not exist "%APP_DIR%\docker-compose.yml" (
        for /d %%D in ("%APP_DIR%\*") do (
            if exist "%%~fD\docker-compose.yml" xcopy "%%~fD\*" "%APP_DIR%\" /E /H /Y >nul
        )
    )

    if not exist "%APP_DIR%\docker-compose.yml" (
        echo [ERROR] docker-compose.yml missing after extraction.
        pause
        exit /b 1
    )
) else (
    echo [4/6] Using existing release in %APP_DIR%.
)

echo [5/6] Starting Xtreme1 services...
pushd "%APP_DIR%"
docker compose up -d
if errorlevel 1 (
    popd
    echo [ERROR] 'docker compose up -d' failed.
    pause
    exit /b 1
)

set /a WEB_WAIT=0
:WAIT_WEB
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "try { $r = Invoke-WebRequest -Uri '%APP_URL%' -UseBasicParsing -TimeoutSec 3; if ($r.StatusCode -ge 200) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>&1
if not errorlevel 1 goto WEB_READY
set /a WEB_WAIT+=1
echo   Waiting for %APP_URL%... (!WEB_WAIT!/36)
timeout /t 5 /nobreak >nul
if !WEB_WAIT! lss 36 goto WEB_WAIT

:WEB_READY
echo [6/6] Launching %APP_URL%...
start "" "%APP_URL%"
popd
pause
exit /b 0
