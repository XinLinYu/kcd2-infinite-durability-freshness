@echo off
chcp 65001 >nul
where pwsh >nul 2>nul
if errorlevel 1 (
    echo [ERROR] PowerShell 7 ^(pwsh^) is required to pack CryPak Stored ^(method=0^) archives.
    pause
    exit /b 1
)
pwsh -NoProfile -ExecutionPolicy Bypass -File "%~dp0tools\build_mod.ps1" -Deploy
if errorlevel 1 (
    echo [ERROR] Build or deployment failed.
    pause
    exit /b 1
)
pause
