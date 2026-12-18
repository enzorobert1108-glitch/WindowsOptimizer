@echo off
title WindowsOptimizer - OptiEnzo
powershell.exe -NoProfile -ExecutionPolicy Bypass -STA -File "%~dp0src\WindowsOptimizer.WPF\WindowsOptimizer.ps1"
if errorlevel 1 (
  echo.
  echo WindowsOptimizer a eu un probleme. Lis le message au-dessus.
  pause
)
