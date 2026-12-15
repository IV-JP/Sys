@echo off
setlocal EnableExtensions

title Install WSL2 and Docker Desktop for Xtreme1

echo ========================================================
echo   Installing Prerequisites: WSL2 ^& Docker Desktop
echo ========================================================
echo.

net session >nul 2>&1
if errorlevel 1 (
    echo [ERROR] Please run this batch file as Administrator.
    pause
    exit /b 1
)

echo [1/2] Checking/Installing WSL2...
wsl --install --no-launch
if errorlevel 1 (
    echo [WARN] 'wsl --install --no-launch' returned a non-zero code. Trying 'wsl --update'...
    wsl --update
)

echo.
echo [2/2] Installing Docker Desktop via winget...
where winget >nul 2>&1
if errorlevel 1 (
    echo [ERROR] 'winget' was not found. Install App Installer from Microsoft Store
    echo or download Docker Desktop from https://www.docker.com/get-started/
    pause
    exit /b 1
)

winget install -e --id Docker.DockerDesktop --accept-package-agreements --accept-source-agreements
if errorlevel 1 (
    echo [ERROR] Docker Desktop installation failed or was cancelled.
    pause
    exit /b 1
)

echo.
echo ========================================================
echo   Prerequisites installation finished.
echo   Please RESTART Windows now, open Docker Desktop,
echo   and then run Install_Run_Xtreme1.bat.
echo ========================================================
pause
exit /b 0