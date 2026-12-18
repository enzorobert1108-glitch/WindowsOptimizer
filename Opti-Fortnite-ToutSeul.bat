@echo off
title Opti Fortnite tout seul
chcp 65001 >nul
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0src\WindowsOptimizer.Core\Profiles\Opti-Fortnite.ps1"
echo.
pause
