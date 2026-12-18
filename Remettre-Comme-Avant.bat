@echo off
title Remettre comme avant
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0src\WindowsOptimizer.Core\Profiles\Opti-Fortnite.ps1" -Restaurer
echo.
pause
