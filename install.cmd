@echo off
setlocal
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0install.ps1" %*
set "installExit=%errorlevel%"
if not "%installExit%"=="0" pause
exit /b %installExit%
