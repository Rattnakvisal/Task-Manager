@echo off
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\run-mobile.ps1" %*
exit /b %errorlevel%
