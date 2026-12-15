@echo off
setlocal EnableExtensions

title Xtreme1 v0.9.3 All-In-One Installer ^& Runner

set "BASE_DIR=C:\Xtreme1"
set "APP_DIR=%BASE_DIR%\xtreme1-v0.9.3"
set "ZIP_PATH=%BASE_DIR%\xtreme1-v0.9.3.zip"
set "FLAG_FILE=%BASE_DIR%\.resume_after_reboot"
set "DOWNLOAD_URL=https://github.com/xtreme1-io/xtreme1/releases/download/v0.9.3/xtreme1-v0.9.3.zip"
set "APP_URL=http://localhost:8190"

echo ========================================================
echo   Xtreme1 v0.9.3 All-In-One Setup ^& Runner
echo   Target: %APP_DIR%
echo ========================================================
echo.

if not exist "%BASE_DIR%" (
    mkdir "%BASE_DIR%" >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] Cannot create %BASE_DIR%. Run Command Prompt as Administrator.
        pause
        exit /b 1
    )
)

:: Check if we just rebooted after installing Docker/WSL
if exist "%FLAG_FILE%" (
    del /f /q "%FLAG_FILE%" >nul 2>&1
    echo [INFO] Resuming after system reboot...
)

:: Step 1: Locate docker.exe on PATH, standard folders, or Registry
echo [1/6] Checking for Docker...
call :FIND_DOCKER
if errorlevel 1 goto :INSTALL_DOCKER

for /f "tokens=*" %%D in ('where docker 2^>nul') do (
    echo   Found Docker CLI: %%D
    goto :DOCKER_FOUND
)

:DOCKER_FOUND
:: Step 2: Ensure Docker engine is running
echo [2/6] Checking Docker engine status...
docker info >nul 2>&1
if errorlevel 1 (
    echo   Docker daemon not active. Starting Docker Desktop...
    if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
        start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    ) else if exist "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe" (
        start "" "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe"
    )

    set "WAIT_COUNT=0"
    :WAIT_DOCKER
    timeout /t 5 /nobreak >nul
    docker info >nul 2>&1
    if not errorlevel 1 goto :ENGINE_READY
    set /a WAIT_COUNT+=1
    echo   Waiting for Docker engine... (%WAIT_COUNT%/30)
    if %WAIT_COUNT% lss 30 goto :WAIT_DOCKER

    echo [ERROR] Docker engine did not start in time. Open Docker Desktop manually and re-run this script.
    pause
    exit /b 1
)

:ENGINE_READY
echo   Docker engine is ready.

docker compose version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'docker compose' plugin is missing. Update Docker Desktop.
    pause
    exit /b 1
)

:: Step 3: Download Xtreme1 v0.9.3 if not already present
echo [3/6] Checking Xtreme1 v0.9.3 release files...
if not exist "%APP_DIR%\docker-compose.yml" (
    if not exist "%ZIP_PATH%" (
        echo   Downloading %DOWNLOAD_URL%...
        curl -fSL --retry 3 --retry-delay 2 "%DOWNLOAD_URL%" -o "%ZIP_PATH%"
        if errorlevel 1 (
            echo   curl failed, trying PowerShell...
            powershell -NoProfile -ExecutionPolicy Bypass -Command ^
                "$ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%ZIP_PATH%'"
            if errorlevel 1 (
                echo [ERROR] Failed to download Xtreme1 v0.9.3 archive.
                pause
                exit /b 1
            )
        )
    ) else (
        echo   Using cached archive %ZIP_PATH%.
    )

    :: Step 4: Extract archive
    echo [4/6] Extracting Xtreme1 v0.9.3 to %APP_DIR%...
    if not exist "%APP_DIR%" (
        mkdir "%APP_DIR%" >nul 2>&1
        if errorlevel 1 (
            echo [ERROR] Failed to create %APP_DIR%.
            pause
            exit /b 1
        )
    )

    tar -xf "%ZIP_PATH%" -C "%APP_DIR%" >nul 2>&1
    if errorlevel 1 (
        powershell -NoProfile -ExecutionPolicy Bypass -Command ^
            "Expand-Archive -Path '%ZIP_PATH%' -DestinationPath '%APP_DIR%' -Force"
        if errorlevel 1 (
            echo [ERROR] Failed to extract %ZIP_PATH%.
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
        echo [ERROR] docker-compose.yml not found after extraction.
        pause
        exit /b 1
    )
) else (
    echo [4/6] Existing Xtreme1 files found in %APP_DIR%.
)

:: Step 5: Start Xtreme1 containers
echo [5/6] Starting Xtreme1 containers...
pushd "%APP_DIR%"
if errorlevel 1 (
    echo [ERROR] Failed to enter %APP_DIR%.
    pause
    exit /b 1
)

docker compose up -d
if errorlevel 1 (
    popd
    echo [ERROR] 'docker compose up -d' failed. Check Docker Desktop and disk space.
    pause
    exit /b 1
)

set "WEB_WAIT=0"
:WAIT_WEB
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "try { $r = Invoke-WebRequest -Uri '%APP_URL%' -UseBasicParsing -TimeoutSec 3; if ($r.StatusCode -ge 200) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>&1
if not errorlevel 1 goto :LAUNCH_BROWSER
set /a WEB_WAIT+=1
echo   Waiting for %APP_URL%... (%WEB_WAIT%/36)
timeout /t 5 /nobreak >nul
if %WEB_WAIT% lss 36 goto :WAIT_WEB

:LAUNCH_BROWSER
:: Step 6: Open browser
echo [6/6] Opening %APP_URL%...
start "" "%APP_URL%"

echo.
echo ========================================================
echo   Xtreme1 v0.9.3 is running.
echo   URL: %APP_URL%
echo   Directory: %APP_DIR%
echo ========================================================
popd
pause
exit /b 0

:FIND_DOCKER
where docker >nul 2>&1
if not errorlevel 1 exit /b 0

if exist "%ProgramFiles%\Docker\Docker\resources\bin\docker.exe" (
    set "PATH=%ProgramFiles%\Docker\Docker\resources\bin;%PATH%"
    exit /b 0
)
if exist "%LocalAppData%\Programs\Docker\Docker\resources\bin\docker.exe" (
    set "PATH=%LocalAppData%\Programs\Docker\Docker\resources\bin;%PATH%"
    exit /b 0
)
for /f "tokens=2*" %%A in ('reg query "HKLM\SOFTWARE\Docker Inc.\Docker Desktop" /v "InstallPath" 2^>nul ^| findstr /i "InstallPath"') do (
    if exist "%%~fB\resources\bin\docker.exe" (
        set "PATH=%%~fB\resources\bin;%PATH%"
        exit /b 0
    )
)
exit /b 1

:INSTALL_DOCKER
echo Docker was not found. Starting prerequisite installation...
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Administrator rights are required to install WSL2 and Docker Desktop.
    echo Right-click this .bat file, choose "Run as administrator", and run it again.
    pause
    exit /b 1
)

echo.
echo [A/2] Installing WSL2 (Windows Subsystem for Linux)...
wsl --install --no-launch
if errorlevel 1 (
    echo   Retrying WSL update...
    wsl --update
)

echo.
echo [B/2] Installing Docker Desktop via winget...
where winget >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'winget' was not found. Install App Installer or Docker Desktop manually.
    pause
    exit /b 1
)

winget install -e --id Docker.DockerDesktop --accept-package-agreements --accept-source-agreements
if errorlevel 1 (
    echo [ERROR] Docker Desktop installation failed.
    pause
    exit /b 1
)

echo. > "%FLAG_FILE%"
echo ========================================================
echo   WSL2 and Docker Desktop installation completed.
echo   A system REBOOT is required before Docker can run.
echo   After restarting Windows and opening Docker Desktop,
echo   run this script again to start Xtreme1 automatically.
echo ========================================================
pause
exit /b 0
