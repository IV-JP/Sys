@echo off
setlocal EnableExtensions EnableDelayedExpansion

title Xtreme1 v0.9.3 All-In-One Auto-Launcher

set "BASE_DIR=C:\Xtreme1"
set "APP_DIR=%BASE_DIR%\xtreme1-v0.9.3"
set "ZIP_PATH=%BASE_DIR%\xtreme1-v0.9.3.zip"
set "FLAG_FILE=%BASE_DIR%\.resume_after_reboot"
set "DOWNLOAD_URL=https://github.com/xtreme1-io/xtreme1/releases/download/v0.9.3/xtreme1-v0.9.3.zip"
set "APP_URL=http://localhost:8190"
set "NEED_REBOOT=0"

echo ========================================================
echo   Xtreme1 v0.9.3 All-In-One Auto-Launcher
echo   Target: %APP_DIR%
echo ========================================================
echo.

:: Ensure base directory exists
if not exist "%BASE_DIR%" (
    mkdir "%BASE_DIR%" >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] Cannot create %BASE_DIR%. Right-click and Run as Administrator.
        pause
        exit /b 1
    )
)

if exist "%FLAG_FILE%" (
    del /f /q "%FLAG_FILE%" >nul 2>&1
    echo [INFO] Resuming after system reboot...
    echo.
)

:: ---------------------------------------------------------
:: STEP 1: Check / Install WSL2
:: ---------------------------------------------------------
echo [1/4] Checking WSL2...
wsl --status >nul 2>&1
if errorlevel 1 (
    echo   WSL2 is not ready or missing. Installing/updating WSL2...
    call :REQUIRE_ADMIN
    if errorlevel 1 exit /b 1

    wsl --install --no-launch
    if errorlevel 1 (
        wsl --update
    )
    set "NEED_REBOOT=1"
) else (
    echo   WSL2 is available.
)

:: ---------------------------------------------------------
:: STEP 2: Check / Download / Install Docker Desktop
:: ---------------------------------------------------------
echo [2/4] Checking Docker Desktop...
call :FIND_DOCKER
if errorlevel 1 (
    echo   Docker Desktop not found. Downloading and installing via winget...
    call :REQUIRE_ADMIN
    if errorlevel 1 exit /b 1

    where winget >nul 2>&1
    if errorlevel 1 (
        echo [ERROR] 'winget' was not found. Opening Docker Desktop download page...
        start "" "https://www.docker.com/products/docker-desktop/"
        echo Install Docker Desktop manually, restart Windows, then re-run this script.
        pause
        exit /b 1
    )

    winget install -e --id Docker.DockerDesktop --accept-package-agreements --accept-source-agreements
    if errorlevel 1 (
        echo [ERROR] Docker Desktop installation failed or was cancelled.
        pause
        exit /b 1
    )
    set "NEED_REBOOT=1"
)

if "%NEED_REBOOT%"=="1" (
    echo. > "%FLAG_FILE%"
    echo.
    echo ========================================================
    echo   WSL2 / Docker Desktop installed successfully.
    echo   A Windows RESTART is required before Docker can run.
    echo   After restarting, run this .bat file again to
    echo   download/launch Xtreme1 automatically.
    echo ========================================================
    pause
    exit /b 0
)

:: Refresh Docker CLI path and start Docker Desktop if not running
call :FIND_DOCKER
docker info >nul 2>&1
if errorlevel 1 (
    echo   Docker engine is stopped. Launching Docker Desktop...
    if exist "%ProgramFiles%\Docker\Docker\Docker Desktop.exe" (
        start "" "%ProgramFiles%\Docker\Docker\Docker Desktop.exe"
    ) else if exist "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe" (
        start "" "%LocalAppData%\Programs\Docker\Docker\Docker Desktop.exe"
    ) else (
        echo [WARN] Could not locate Docker Desktop.exe automatically. Please open it manually.
    )

    set /a WAIT_COUNT=0
    goto :WAIT_DOCKER_LOOP
)
goto :DOCKER_READY

:WAIT_DOCKER_LOOP
timeout /t 5 /nobreak >nul
docker info >nul 2>&1
if not errorlevel 1 goto :DOCKER_READY
set /a WAIT_COUNT+=1
echo   Waiting for Docker engine... (!WAIT_COUNT!/30)
if !WAIT_COUNT! lss 30 goto :WAIT_DOCKER_LOOP

echo [ERROR] Docker engine did not start in time. Open Docker Desktop manually and re-run this script.
pause
exit /b 1

:DOCKER_READY
echo   Docker engine is ready.

docker compose version >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'docker compose' plugin is missing. Please update Docker Desktop.
    pause
    exit /b 1
)

:: ---------------------------------------------------------
:: STEP 3: Check / Download / Extract Xtreme1 v0.9.3
:: ---------------------------------------------------------
echo [3/4] Checking Xtreme1 v0.9.3 files...
if not exist "%APP_DIR%\docker-compose.yml" (
    if not exist "%ZIP_PATH%" (
        echo   Downloading Xtreme1 v0.9.3 from GitHub...
        curl -fSL --retry 3 --retry-delay 2 "%DOWNLOAD_URL%" -o "%ZIP_PATH%"
        if errorlevel 1 (
            echo   curl failed, trying PowerShell...
            powershell -NoProfile -ExecutionPolicy Bypass -Command ^
                "$ProgressPreference='SilentlyContinue'; Invoke-WebRequest -Uri '%DOWNLOAD_URL%' -OutFile '%ZIP_PATH%'"
            if errorlevel 1 (
                echo [ERROR] Failed to download Xtreme1 v0.9.3. Check your internet connection.
                pause
                exit /b 1
            )
        )
    ) else (
        echo   Using cached archive: %ZIP_PATH%
    )

    echo   Extracting archive to %APP_DIR%...
    if not exist "%APP_DIR%" mkdir "%APP_DIR%" >nul 2>&1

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

    :: Flatten nested folder if docker-compose.yml extracted into a subfolder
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
    echo   Xtreme1 files found. Skipping download.
)

:: ---------------------------------------------------------
:: STEP 4: Start Containers & Auto-Open Browser
:: ---------------------------------------------------------
echo [4/4] Starting Xtreme1 containers...
pushd "%APP_DIR%"
docker compose up -d
if errorlevel 1 (
    popd
    echo [ERROR] 'docker compose up -d' failed. Check Docker Desktop, RAM, and disk space.
    pause
    exit /b 1
)

set /a WEB_WAIT=0
:WAIT_WEB_LOOP
powershell -NoProfile -ExecutionPolicy Bypass -Command ^
    "try { $r = Invoke-WebRequest -Uri '%APP_URL%' -UseBasicParsing -TimeoutSec 3; if ($r.StatusCode -ge 200) { exit 0 } else { exit 1 } } catch { exit 1 }" >nul 2>&1
if not errorlevel 1 goto :LAUNCH_BROWSER
set /a WEB_WAIT+=1
echo   Waiting for %APP_URL%... (!WEB_WAIT!/36)
timeout /t 5 /nobreak >nul
if !WEB_WAIT! lss 36 goto :WAIT_WEB_LOOP

:LAUNCH_BROWSER
echo.
echo Opening %APP_URL% in your default browser...
start "" "%APP_URL%"

echo ========================================================
echo   Xtreme1 v0.9.3 is running!
echo   URL: %APP_URL%
echo   Directory: %APP_DIR%
echo ========================================================
popd
exit /b 0

:: ---------------------------------------------------------
:: HELPER SUBROUTINES
:: ---------------------------------------------------------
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

:REQUIRE_ADMIN
net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Administrator rights are required to install WSL2 or Docker Desktop.
    echo Right-click this .bat file and choose "Run as administrator".
    pause
    exit /b 1
)
exit /b 0