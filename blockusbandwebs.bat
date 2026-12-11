@echo off
net session >nul 2>&1
if %errorLevel% neq 0 (
    powershell -Command "Start-Process '%~f0' -Verb RunAs"
    exit /b
)

echo [1/3] Re-enabling USB storage devices...
reg add HKLM\SYSTEM\CurrentControlSet\Services\USBSTOR /v Start /t REG_DWORD /d 3 /f

echo [2/3] Restoring default Windows Hosts file...
(
    echo # Copyright (c) 1993-2006 Microsoft Corp.
    echo #
    echo # This is a sample HOSTS file used by Microsoft TCP/IP for Windows.
    echo #
    echo # This file contains the mappings of IP addresses to host names. Each
    echo # entry should be kept on an individual line. The IP address should
    echo # be placed in the first column followed by the corresponding host name.
    echo # The IP address and the host name should be separated by at least one
    echo # space.
    echo #
    echo # Additionally, comments (such as these) may be inserted on individual
    echo # lines or following the machine name for individual computers denoted
    echo # with a # symbol.
    echo #
    echo # For example:
    echo #
    echo #      127.0.0.1 localhost
    echo #      ::1       localhost
    echo 127.0.0.1 localhost
    echo ::1       localhost
) > %windir%\System32\drivers\etc\hosts

echo [3/3] Flushing DNS resolver cache...
ipconfig /flushdns

echo.
echo All USB storage and website blocks have been removed.
pause
