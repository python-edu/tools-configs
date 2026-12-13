@echo off
powershell.exe -NoProfile -File "%~dp0INSTALL.ps1"
if errorlevel 1 echo Installation failed.
pause
