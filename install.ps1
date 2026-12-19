<# 
.SYNOPSIS
  Instala ani-cli en Windows (PowerShell/CMD launchers + ani-cli-core).

.DESCRIPTION
  Descarga los archivos oficiales desde una URL base HTTPS configurable, los valida
  de forma básica y los instala en un directorio del usuario (por defecto).

  Recomendado (inspeccionar antes de ejecutar):
    Invoke-WebRequest -Uri "<BASE_URL>/install.ps1" -OutFile install.ps1
    Get-Content .\install.ps1
    powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1

  Instalación de una sola línea (descarga a archivo temporal y ejecuta):
    $f="$env:TEMP\ani-cli-install.ps1"; Invoke-WebRequest -Uri "<BASE_URL>/install.ps1" -OutFile $f; powershell -NoProfile -ExecutionPolicy Bypass -File $f

  Variables de entorno:
    ANI_CLI_INSTALL_BASE_URL  URL base HTTPS donde están ani-cli-core, ani-cli.ps1, ani-cli.cmd (sin / final)
    ANI_CLI_INSTALL_REPO      owner/repo para la URL raw de GitHub por defecto (default: PatrickPotato/ani-cli)
    ANI_CLI_INSTALL_REF       ref/branch/tag para la URL raw por defecto (default: main)
    ANI_CLI_INSTALL_DIR       directorio de instalación (default: %LOCALAPPDATA%\Programs\ani-cli\bin)
    ANI_CLI_INSTALL_LIB_DIR   directorio para ani-cli-core (default: %LOCALAPPDATA%\Programs\ani-cli\lib)

.NOTES
  Este instalador NO requiere privilegios de administrador.
  No sobrescribe configuración/historial del usuario.
  La ejecución nativa de ani-cli en Windows actualmente requiere Git Bash (Git for Windows)
  porque el núcleo (ani-cli-core) es un script POSIX shell. Ver README para detalles.
#>

[CmdletBinding()]
param()

$ErrorActionPreference = 'Stop'

function Write-Info([string]$msg) { Write-Host $msg }
function Write-Warn([string]$msg) { Write-Warning $msg }
function Fail([string]$msg) { Write-Error $msg; exit 1 }

function Get-BaseUrl {
    if ($env:ANI_CLI_INSTALL_BASE_URL) { return $env:ANI_CLI_INSTALL_BASE_URL.TrimEnd('/') }
    $repo = if ($env:ANI_CLI_INSTALL_REPO) { $env:ANI_CLI_INSTALL_REPO } else { 'PatrickPotato/ani-cli' }
    $ref = if ($env:ANI_CLI_INSTALL_REF) { $env:ANI_CLI_INSTALL_REF } else { 'main' }
    return "https://raw.githubusercontent.com/$repo/$ref"
}

function Assert-HttpsUrl([string]$url) {
    if ($url -notmatch '^https://') { Fail "La URL debe usar HTTPS: $url" }
}

function Get-InstallDirs {
    $base = if ($env:LOCALAPPDATA) { $env:LOCALAPPDATA } else { Join-Path $HOME 'AppData\Local' }
    $bin = if ($env:ANI_CLI_INSTALL_DIR) { $env:ANI_CLI_INSTALL_DIR } else { Join-Path $base 'Programs\ani-cli\bin' }
    $lib = if ($env:ANI_CLI_INSTALL_LIB_DIR) { $env:ANI_CLI_INSTALL_LIB_DIR } else { Join-Path $base 'Programs\ani-cli\lib' }
    return @{ Bin = $bin; Lib = $lib }
}

function Ensure-Dir([string]$path) {
    if (-not (Test-Path -LiteralPath $path)) {
        New-Item -ItemType Directory -Force -Path $path | Out-Null
    }
}

function Download-File([string]$url, [string]$dest) {
    Assert-HttpsUrl $url
    Write-Info "Descargando $url"
    try {
        Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
    } catch {
        Fail "No se pudo descargar $url. $($_.Exception.Message)"
    }
    if (-not (Test-Path -LiteralPath $dest)) { Fail "No se descargó el archivo: $dest" }
    $item = Get-Item -LiteralPath $dest
    if ($item.Length -lt 10) { Fail "Descarga sospechosamente pequeña: $url" }
}

function Verify-TextFile([string]$path, [string]$pattern, [string]$label) {
    $content = Get-Content -LiteralPath $path -Raw -ErrorAction Stop
    if ($content -notmatch $pattern) { Fail "El archivo descargado no parece válido ($label): $path" }
}

function Install-Atomically([string]$src, [string]$dest) {
    $tmpDest = "$dest.tmp.$PID"
    Copy-Item -LiteralPath $src -Destination $tmpDest -Force
    Move-Item -LiteralPath $tmpDest -Destination $dest -Force
}

function Add-ToUserPath([string]$dir) {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    if (-not $current) { $current = '' }
    $parts = $current.Split(';') | Where-Object { $_ -ne '' }
    if ($parts -contains $dir) {
        Write-Info "PATH de usuario ya contiene: $dir"
        return $false
    }
    $new = if ($current.TrimEnd(';')) { $current.TrimEnd(';') + ';' + $dir } else { $dir }
    [Environment]::SetEnvironmentVariable('Path', $new, 'User')
    $env:Path = "$env:Path;$dir"
    Write-Info "Se añadió al PATH de usuario: $dir"
    Write-Info "Abre una nueva terminal para que PATH se actualice en otras sesiones."
    return $true
}

function Test-CommandExists([string]$name) {
    return [bool](Get-Command $name -ErrorAction SilentlyContinue)
}

function Check-RuntimeDeps {
    $missing = @()
    # Git Bash is currently required because core is POSIX shell
    $bashCandidates = @()
    if ($env:GIT_INSTALL_ROOT) { $bashCandidates += (Join-Path $env:GIT_INSTALL_ROOT 'bin\bash.exe') }
    $bashCandidates += (Join-Path $env:ProgramFiles 'Git\bin\bash.exe')
    $bashCandidates += (Join-Path ${env:ProgramFiles(x86)} 'Git\bin\bash.exe')
    if ($env:LOCALAPPDATA) { $bashCandidates += (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe') }
    $bashFound = $false
    foreach ($c in $bashCandidates) { if ($c -and (Test-Path -LiteralPath $c)) { $bashFound = $true; break } }
    if (-not $bashFound) {
        Write-Warn "No se encontró Git Bash. El núcleo actual de ani-cli es un script POSIX y requiere bash (Git for Windows)."
        Write-Warn "Instálalo con: winget install --id Git.Git -e  (o scoop install git)"
    }
    foreach ($dep in @('curl','fzf')) {
        if (-not (Test-CommandExists $dep)) { $missing += $dep }
    }
    if (-not (Test-CommandExists 'mpv') -and -not (Test-CommandExists 'vlc')) {
        Write-Warn "No se encontró mpv ni vlc. Instala un reproductor (recomendado: mpv)."
    }
    if ($missing.Count -gt 0) {
        Write-Warn "Faltan dependencias: $($missing -join ', ')"
        Write-Warn "Puedes instalarlas con Scoop/winget/choco según prefieras."
    }
}

# Main
$baseUrl = Get-BaseUrl
Assert-HttpsUrl $baseUrl
$dirs = Get-InstallDirs

Write-Info "ani-cli installer (Windows)"
Write-Info "Origen:  $baseUrl"
Write-Info "Bin:     $($dirs.Bin)"
Write-Info "Lib:     $($dirs.Lib)"
Write-Info ""

Ensure-Dir $dirs.Bin
Ensure-Dir $dirs.Lib

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ani-cli-install-" + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null
try {
    $coreSrc = Join-Path $tmp 'ani-cli-core'
    $ps1Src  = Join-Path $tmp 'ani-cli.ps1'
    $cmdSrc  = Join-Path $tmp 'ani-cli.cmd'

    Download-File "$baseUrl/ani-cli-core" $coreSrc
    Download-File "$baseUrl/ani-cli.ps1"  $ps1Src
    Download-File "$baseUrl/ani-cli.cmd"  $cmdSrc

    Verify-TextFile $coreSrc '^#!/bin/sh' 'ani-cli-core shell script'
    Verify-TextFile $coreSrc 'version_number=' 'ani-cli-core version'
    Verify-TextFile $ps1Src 'ANI_CLI_WINDOWS' 'ani-cli.ps1 launcher'
    Verify-TextFile $cmdSrc 'ANI_CLI_WINDOWS' 'ani-cli.cmd launcher'

    # Bake default update URL when placeholder is present.
    $coreContent = Get-Content -LiteralPath $coreSrc -Raw
    if ($coreContent -match '__ANI_CLI_DEFAULT_UPDATE_URL__') {
        $coreContent = $coreContent.Replace('__ANI_CLI_DEFAULT_UPDATE_URL__', "$baseUrl/ani-cli-core")
        Set-Content -LiteralPath $coreSrc -Value $coreContent -NoNewline
    }

    Install-Atomically $coreSrc (Join-Path $dirs.Lib 'ani-cli-core')
    Install-Atomically $ps1Src  (Join-Path $dirs.Bin 'ani-cli.ps1')
    Install-Atomically $cmdSrc  (Join-Path $dirs.Bin 'ani-cli.cmd')

    # Also place a copy of core next to bin launchers for the current launcher layout
    Install-Atomically $coreSrc (Join-Path $dirs.Bin 'ani-cli-core')

    Add-ToUserPath $dirs.Bin | Out-Null
    Check-RuntimeDeps

    Write-Info ""
    Write-Info "Instalación completada."
    Write-Info "Prueba con: ani-cli.cmd --version  (CMD) o ani-cli.ps1 --version (PowerShell)"
    Write-Info "Si acabas de modificar PATH, abre una terminal nueva."
} finally {
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
