@echo off
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install-windows.ps1" -Uninstall %*
set "RC=%ERRORLEVEL%"
echo.
pause
exit /b %RC%
