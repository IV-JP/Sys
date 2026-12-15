@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Xtreme1 v0.9.3 Runner (Docker Ready)

set "BASE_DIR=C:\Xtreme1"
set "APP_DIR=%BASE_DIR%\xtreme1-v0.9.3"
set "ZIP_PATH=%BASE_DIR%\xtreme1-v0.9.3.zip"
set "DOWNLOAD_URL=https://github.com/xtreme1-io/xtreme1/releases/download/v0.9.3/xtreme1-v0.9.3.zip"
set "APP_URL=http://localhost:8190"

echo ========================================================
echo   Xtreme1 v0.9.3 Runner
echo   Folder: %APP_DIR%
echo ========================================================
echo.

if not exist "%BASE_DIR%" (
    mkdir "%BASE_DIR%" >nul 2>&1 || (
        echo [ERROR] Could not create %BASE_DIR%.
        pause
        exit /b 1
    )
)

:: Locate docker.exe on PATH or standard Docker Desktop folders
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
    echo [ERROR] docker.exe not found. Verify Docker Desktop is installed and open a new Command Prompt.
    pause
    exit /b 1
)

:: Ensure Docker Desktop daemon is running
docker info >nul 2>&1
if errorlevel 1 (
    echo [INFO] Starting Docker Desktop...
    if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
        start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    ) else if exist "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe" (
        start "" "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe"
    )

    set /a WAIT_COUNT=0
    :WAIT_DOCKER
    timeout /t 5 /nobreak >nul
    docker info >nul 2>&1
    if not errorlevel 1 goto DOCKER_OK
    set /a WAIT_COUNT+=1
    echo   Waiting for Docker engine... (!WAIT_COUNT!/24)
    if !WAIT_COUNT! lss 24 goto WAIT_DOCKER

    echo [ERROR] Docker engine did not respond in time.
    pause
    exit /b 1
)

:DOCKER_OK
docker compose version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'docker compose' plugin is missing. Update Docker Desktop.
    pause
    exit /b 1
)

:: Download and extract Xtreme1 v0.9.3 if docker-compose.yml is not present yet
if not exist "%APP_DIR%\docker-compose.yml" (
    if not exist "%ZIP_PATH%" (
        echo [INFO] Downloading Xtreme1 v0.9.3 archive...
        curl -fSL --retry 3 --retry-delay 2 "%DOWNLOAD_URL%" -o "%ZIP_PATH%"
        if errorlevel 1 (
            powershell -NoProfile -ExecutionPolicy Bypass -Command ^
                "$ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%ZIP_PATH%'"
            if errorlevel 1 (
                echo [ERROR] Failed to download Xtreme1 v0.9.3.
                pause
                exit /b 1
            )
        )
    )

    echo [INFO] Extracting Xtreme1 v0.9.3 to %APP_DIR%...
    if not exist "%APP_DIR%" mkdir "%APP_DIR%" >nul 2>&1
    tar -xf "%ZIP_PATH%" -C "%APP_DIR%" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -ExecutionPolicy Bypass -Command ^
            "Expand-Archive -Path '%ZIP_PATH%' -DestinationPath '%APP_DIR%' -Force"
        if errorlevel 1 (
            echo [ERROR] Extraction failed.
            pause
            exit /b 1
        )
    )

    if not exist "%APP_DIR%\docker-compose.yml" (
        for /d %%D in ("%APP_DIR%\*") do (
            if exist "%%~fD\docker-compose.yml" (
                xcopy "%%~fD\*" "%APP_DIR%\" /E /H /Y >nul
            )
        )
    )

    if not exist "%APP_DIR%\docker-compose.yml" (
        echo [ERROR] docker-compose.yml was not found after extraction.
        pause
        exit /b 1
    )
)

echo [INFO] Starting Xtreme1 containers in %APP_DIR%...
pushd "%APP_DIR%"
docker compose up -d
if errorlevel 1 (
    popd
    echo [ERROR] 'docker compose up -d' failed. Check Docker Desktop containers and logs.
    pause
    exit /b 1
)

set /a WEB_WAIT=0
:WAIT_WEB
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "try { $r = Invoke-WebRequest -Uri '%APP_URL%' -UseBasicParsing -TimeoutSec 3; if ($r.StatusCode -ge 200) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>&1
if not errorlevel 1 goto OPEN_UI
set /a WEB_WAIT+=1
echo   Waiting for %APP_URL%... (!WEB_WAIT!/36)
timeout /t 5 /nobreak >nul
if !WEB_WAIT! lss 36 goto WAIT_WEB

:OPEN_UI
echo [INFO] Opening %APP_URL%...
start "" "%APP_URL%"

echo.
echo ========================================================
echo   Xtreme1 is running.
echo   Browser URL: %APP_URL%
echo   Project Dir: %APP_DIR%
echo ========================================================
popd
pause
exit /b 0