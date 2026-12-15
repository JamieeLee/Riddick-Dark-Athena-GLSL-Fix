@echo off
setlocal
title Riddick - GLSL compatibility fix
if "%~1"=="" (
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Riddick.ps1"
) else (
    "%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe" -NoProfile -STA -ExecutionPolicy Bypass -File "%~dp0Riddick.ps1" -ShaderPath "%~1"
)
set "result=%errorlevel%"
if not "%result%"=="0" pause
exit /b %result%
