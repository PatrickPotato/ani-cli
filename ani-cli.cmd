@echo off
setlocal

rem ani-cli launcher for CMD and PowerShell.
rem The execution policy is relaxed only for this child PowerShell process,
rem never for the system or the user profile. This keeps `ani-cli` working
rem when .ps1 scripts are blocked by the default execution policy.
set "PS_EXE=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if not exist "%PS_EXE%" set "PS_EXE=powershell.exe"

rem Prefer the non-conflicting copy installed next to the .cmd, then the lib
rem layout, then a same-directory ani-cli.ps1 (package manager / legacy).
set "PS1="
if exist "%~dp0ani-cli-launcher.ps1" set "PS1=%~dp0ani-cli-launcher.ps1"
if not defined PS1 if exist "%~dp0..\lib\ani-cli.ps1" set "PS1=%~dp0..\lib\ani-cli.ps1"
if not defined PS1 if exist "%~dp0ani-cli.ps1" set "PS1=%~dp0ani-cli.ps1"

if not defined PS1 (
    >&2 echo No se encontró ani-cli.ps1 junto al lanzador de Windows.
    exit /b 1
)

"%PS_EXE%" -NoProfile -ExecutionPolicy Bypass -File "%PS1%" %*
exit /b %ERRORLEVEL%
