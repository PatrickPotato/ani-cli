@echo off
setlocal

set "BASH_EXE="

if defined ANI_CLI_SH if exist "%ANI_CLI_SH%" set "BASH_EXE=%ANI_CLI_SH%"
if not defined BASH_EXE if defined GIT_INSTALL_ROOT if exist "%GIT_INSTALL_ROOT%\bin\bash.exe" set "BASH_EXE=%GIT_INSTALL_ROOT%\bin\bash.exe"
if not defined BASH_EXE if defined GIT_INSTALL_ROOT if exist "%GIT_INSTALL_ROOT%\usr\bin\bash.exe" set "BASH_EXE=%GIT_INSTALL_ROOT%\usr\bin\bash.exe"
if not defined BASH_EXE if defined SCOOP if exist "%SCOOP%\apps\git\current\bin\bash.exe" set "BASH_EXE=%SCOOP%\apps\git\current\bin\bash.exe"
if not defined BASH_EXE if defined SCOOP if exist "%SCOOP%\apps\msys2\current\usr\bin\bash.exe" set "BASH_EXE=%SCOOP%\apps\msys2\current\usr\bin\bash.exe"
if not defined BASH_EXE if exist "%USERPROFILE%\scoop\apps\git\current\bin\bash.exe" set "BASH_EXE=%USERPROFILE%\scoop\apps\git\current\bin\bash.exe"
if not defined BASH_EXE if exist "%USERPROFILE%\scoop\apps\msys2\current\usr\bin\bash.exe" set "BASH_EXE=%USERPROFILE%\scoop\apps\msys2\current\usr\bin\bash.exe"
if not defined BASH_EXE if defined SCOOP_GLOBAL if exist "%SCOOP_GLOBAL%\apps\git\current\bin\bash.exe" set "BASH_EXE=%SCOOP_GLOBAL%\apps\git\current\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramData%\scoop\apps\git\current\bin\bash.exe" set "BASH_EXE=%ProgramData%\scoop\apps\git\current\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles%\Git\usr\bin\bash.exe" set "BASH_EXE=%ProgramFiles%\Git\usr\bin\bash.exe"
if not defined BASH_EXE if exist "%ProgramFiles(x86)%\Git\bin\bash.exe" set "BASH_EXE=%ProgramFiles(x86)%\Git\bin\bash.exe"
if not defined BASH_EXE if exist "%LocalAppData%\Programs\Git\bin\bash.exe" set "BASH_EXE=%LocalAppData%\Programs\Git\bin\bash.exe"
if not defined BASH_EXE for %%I in (bash.exe) do if not defined BASH_EXE if not "%%~$PATH:I"=="" set "BASH_EXE=%%~$PATH:I"
if not defined BASH_EXE for %%I in (sh.exe) do if not defined BASH_EXE if not "%%~$PATH:I"=="" set "BASH_EXE=%%~$PATH:I"

if not defined BASH_EXE (
    >&2 echo ani-cli necesita un shell POSIX ^(bash/sh^) para ejecutar el nucleo.
    >&2 echo Instala Git for Windows ^(winget install --id Git.Git -e / scoop install git^) o MSYS2.
    >&2 echo Tambien puedes definir ANI_CLI_SH con la ruta a bash.exe/sh.exe.
    exit /b 1
)

if not exist "%~dp0ani-cli-core" (
    >&2 echo No se encontró ani-cli-core junto al launcher de Windows.
    exit /b 1
)

set "ANI_CLI_WINDOWS=1"
set "ANI_CLI_PACKAGE_MANAGER=scoop"
set "ANI_CLI_NAME=ani-cli"
set "ANI_CLI_LOG_TAG=ani-cli"
set "ANI_CLI_STATE_NAME=ani-cli"
"%BASH_EXE%" "%~dp0ani-cli-core" %*
exit /b %ERRORLEVEL%
