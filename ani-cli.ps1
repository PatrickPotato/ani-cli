$ErrorActionPreference = "Stop"

$bashCandidates = @()
# Explicit override
if ($env:ANI_CLI_SH) {
    $bashCandidates += $env:ANI_CLI_SH
}
# Common POSIX sh runtimes on Windows (Git Bash, MSYS2, Cygwin, busybox)
if ($env:GIT_INSTALL_ROOT) {
    $bashCandidates += (Join-Path $env:GIT_INSTALL_ROOT "bin\bash.exe")
    $bashCandidates += (Join-Path $env:GIT_INSTALL_ROOT "usr\bin\bash.exe")
}
if ($env:SCOOP) {
    $bashCandidates += (Join-Path $env:SCOOP "apps\git\current\bin\bash.exe")
    $bashCandidates += (Join-Path $env:SCOOP "apps\msys2\current\usr\bin\bash.exe")
    $bashCandidates += (Join-Path $env:SCOOP "shims\bash.exe")
    $bashCandidates += (Join-Path $env:SCOOP "shims\sh.exe")
}
$bashCandidates += (Join-Path $env:USERPROFILE "scoop\apps\git\current\bin\bash.exe")
$bashCandidates += (Join-Path $env:USERPROFILE "scoop\apps\msys2\current\usr\bin\bash.exe")
if ($env:SCOOP_GLOBAL) {
    $bashCandidates += (Join-Path $env:SCOOP_GLOBAL "apps\git\current\bin\bash.exe")
}
if ($env:ProgramData) {
    $bashCandidates += (Join-Path $env:ProgramData "scoop\apps\git\current\bin\bash.exe")
}
if ($env:ProgramFiles) {
    $bashCandidates += (Join-Path $env:ProgramFiles "Git\bin\bash.exe")
    $bashCandidates += (Join-Path $env:ProgramFiles "Git\usr\bin\bash.exe")
}
if (${env:ProgramFiles(x86)}) {
    $bashCandidates += (Join-Path ${env:ProgramFiles(x86)} "Git\bin\bash.exe")
}
if ($env:LocalAppData) {
    $bashCandidates += (Join-Path $env:LocalAppData "Programs\Git\bin\bash.exe")
}
# PATH fallbacks (bash/sh/busybox providing sh)
foreach ($name in @('bash.exe','sh.exe','busybox.exe')) {
    $cmd = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
    if ($cmd) { $bashCandidates += $cmd.Source }
}

$bashExe = $null
foreach ($c in $bashCandidates) {
    if ($c -and (Test-Path -LiteralPath $c)) { $bashExe = $c; break }
}
if (-not $bashExe) {
    [Console]::Error.WriteLine("ani-cli necesita un shell POSIX (bash/sh) para ejecutar el núcleo.")
    [Console]::Error.WriteLine("Opciones: instala Git for Windows (winget install --id Git.Git -e / scoop install git) o MSYS2.")
    [Console]::Error.WriteLine("También puedes definir ANI_CLI_SH con la ruta a bash.exe/sh.exe.")
    exit 1
}

$corePath = Join-Path $PSScriptRoot "ani-cli-core"
if (-not (Test-Path $corePath)) {
    [Console]::Error.WriteLine("No se encontró ani-cli-core junto al launcher de Windows.")
    exit 1
}

$env:ANI_CLI_WINDOWS = "1"
$scoopRoots = @($env:SCOOP, $env:SCOOP_GLOBAL)
if ($env:ProgramData) { $scoopRoots += (Join-Path $env:ProgramData "scoop") }
foreach ($scoopRoot in $scoopRoots) {
    if ($scoopRoot -and ($PSScriptRoot -like (Join-Path $scoopRoot "apps\ani-cli\*"))) {
        $env:ANI_CLI_PACKAGE_MANAGER = "scoop"
        break
    }
}
$env:ANI_CLI_NAME = "ani-cli"
$env:ANI_CLI_LOG_TAG = "ani-cli"
$env:ANI_CLI_STATE_NAME = "ani-cli"

& $bashExe $corePath @args
exit $LASTEXITCODE
