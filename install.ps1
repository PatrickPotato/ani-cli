<#
.SYNOPSIS
  Instala ani-cli en Windows (lanzadores PowerShell/CMD + ani-cli-core).

.DESCRIPTION
  Descarga los archivos oficiales desde una URL base HTTPS, valida que sean los
  artefactos esperados y los instala en el perfil del usuario. No requiere
  privilegios de administrador.

  Instalación recomendada (una línea, desde PowerShell):
    curl.exe -fsSL "<BASE_URL>/install.ps1" -o "$env:TEMP\ani-cli-install.ps1"; if ($LASTEXITCODE -eq 0) { powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\ani-cli-install.ps1" }; Remove-Item "$env:TEMP\ani-cli-install.ps1" -ErrorAction SilentlyContinue

  El instalador deja un lanzador ani-cli.cmd en el PATH. Ejecuta `ani-cli`
  directamente desde PowerShell; no necesitas escribir ani-cli.ps1.

  Variables de entorno:
    ANI_CLI_INSTALL_BASE_URL  URL base HTTPS donde están ani-cli-core, ani-cli.ps1, ani-cli.cmd
    ANI_CLI_INSTALL_REPO      owner/repo para la URL raw de GitHub por defecto (default: PatrickPotato/ani-cli)
    ANI_CLI_INSTALL_REF       ref/branch/tag para la URL raw por defecto (default: main)
    ANI_CLI_INSTALL_DIR       directorio de instalación (default: %LOCALAPPDATA%\Programs\ani-cli\bin)
    ANI_CLI_INSTALL_LIB_DIR   directorio para ani-cli-core (default: %LOCALAPPDATA%\Programs\ani-cli\lib)
    ANI_CLI_INSTALL_OS        override de pruebas para el SO detectado
    ANI_CLI_INSTALL_ARCH      override de pruebas para la arquitectura detectada

.NOTES
  Este instalador NO requiere privilegios de administrador.
  No cambia la política de ejecución de PowerShell.
  No borra datos ni configuración existentes del usuario.
  ani-cli-core sigue siendo un script POSIX: en Windows requiere Git Bash,
  MSYS2 u otro runtime bash/sh. Ver README para detalles.
#>

[CmdletBinding()]
param(
    [switch]$NoPath,
    [switch]$SkipDeps
)

$ErrorActionPreference = 'Stop'

$script:DefaultRepo = 'PatrickPotato/ani-cli'
$script:DefaultRef = 'main'

function Write-Info([string]$msg) { Write-Host $msg }
function Write-Warn([string]$msg) { Write-Warning $msg }
function Fail([string]$msg) { throw [System.InvalidOperationException]::new($msg) }

function Get-BaseUrl {
    if ($env:ANI_CLI_INSTALL_BASE_URL) { return $env:ANI_CLI_INSTALL_BASE_URL.TrimEnd('/') }
    $repo = if ($env:ANI_CLI_INSTALL_REPO) { $env:ANI_CLI_INSTALL_REPO } else { $script:DefaultRepo }
    $ref = if ($env:ANI_CLI_INSTALL_REF) { $env:ANI_CLI_INSTALL_REF } else { $script:DefaultRef }
    return "https://raw.githubusercontent.com/$repo/$ref"
}

function Assert-HttpsUrl([string]$url) {
    if ($url -notmatch '^https://') { Fail "La URL debe usar HTTPS: $url" }
}

function Convert-Architecture([string]$raw) {
    if ([string]::IsNullOrWhiteSpace($raw)) { return 'unknown' }
    switch -Regex ($raw.Trim().ToUpperInvariant()) {
        '^(AMD64|X86_64|X64)$' { return 'x86_64' }
        '^(ARM64|AARCH64)$' { return 'arm64' }
        '^(X86|I386|I686)$' { return 'x86' }
        '^(ARM|ARMV7|ARMV6)$' { return 'arm' }
        default { return $raw.Trim().ToLowerInvariant() }
    }
}

function Get-Platform {
    $rawOs = if ($env:ANI_CLI_INSTALL_OS) {
        $env:ANI_CLI_INSTALL_OS
    } elseif ($env:OS -eq 'Windows_NT' -or $IsWindows) {
        'Windows'
    } else {
        'Unknown'
    }
    if ($rawOs -notmatch '^(?i)windows') {
        Fail "Este instalador es para Windows. Sistema detectado: $rawOs"
    }

    $rawArch = if ($env:ANI_CLI_INSTALL_ARCH) {
        $env:ANI_CLI_INSTALL_ARCH
    } elseif ($env:PROCESSOR_ARCHITEW6432) {
        $env:PROCESSOR_ARCHITEW6432
    } else {
        $env:PROCESSOR_ARCHITECTURE
    }

    return @{
        Os = 'windows'
        Arch = Convert-Architecture $rawArch
        RawOs = $rawOs
        RawArch = $rawArch
    }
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
    if (Test-Path -LiteralPath $dest) { Remove-Item -LiteralPath $dest -Force }

    $curl = Get-Command curl.exe -ErrorAction SilentlyContinue
    if ($curl) {
        & $curl.Source --fail --silent --show-error --location `
            --proto '=https' --proto-redir '=https' --tlsv1.2 `
            --connect-timeout 20 --max-time 300 --output $dest $url
        $code = $LASTEXITCODE
        if ($code -ne 0) {
            Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
            Fail "No se pudo descargar $url (curl.exe salió con $code)."
        }
    } else {
        # Windows 10+ includes curl.exe. This fallback keeps older systems usable.
        try {
            [Net.ServicePointManager]::SecurityProtocol = [Net.ServicePointManager]::SecurityProtocol -bor [Net.SecurityProtocolType]::Tls12
            Invoke-WebRequest -Uri $url -OutFile $dest -UseBasicParsing
        } catch {
            Remove-Item -LiteralPath $dest -Force -ErrorAction SilentlyContinue
            Fail "No se pudo descargar $url. $($_.Exception.Message)"
        }
    }

    if (-not (Test-Path -LiteralPath $dest)) { Fail "No se descargó el archivo: $dest" }
    $item = Get-Item -LiteralPath $dest
    if ($item.Length -lt 10) { Fail "Descarga sospechosamente pequeña: $url" }
}

function Verify-TextFile([string]$path, [string]$pattern, [string]$label) {
    $content = Get-Content -LiteralPath $path -Raw -Encoding UTF8 -ErrorAction Stop
    if ($content -notmatch $pattern) { Fail "El archivo descargado no parece válido ($label): $path" }
}

function Install-Atomically([string]$src, [string]$dest) {
    $tmpDest = "$dest.tmp.$PID"
    try {
        Copy-Item -LiteralPath $src -Destination $tmpDest -Force
        Move-Item -LiteralPath $tmpDest -Destination $dest -Force
    } catch {
        Remove-Item -LiteralPath $tmpDest -Force -ErrorAction SilentlyContinue
        throw
    }
}

function Merge-PathEntries {
    param(
        [string[]]$Entries,
        [string]$Directory
    )
    $target = $Directory.Trim()
    if ($target.Length -gt 3) { $target = $target.TrimEnd('\') }
    $result = [System.Collections.Generic.List[string]]::new()
    $seen = [System.Collections.Generic.HashSet[string]]::new([System.StringComparer]::OrdinalIgnoreCase)

    if (-not [string]::IsNullOrWhiteSpace($target)) {
        [void]$result.Add($target)
        [void]$seen.Add($target)
    }

    foreach ($entry in @($Entries)) {
        if ([string]::IsNullOrWhiteSpace($entry)) { continue }
        $trimmed = $entry.Trim()
        if ($trimmed.Length -gt 3) { $trimmed = $trimmed.TrimEnd('\') }
        if ([string]::IsNullOrWhiteSpace($trimmed)) { continue }
        if ($seen.Add($trimmed)) { [void]$result.Add($trimmed) }
    }
    return $result.ToArray()
}

function Add-ToUserPath([string]$Directory) {
    $current = [Environment]::GetEnvironmentVariable('Path', 'User')
    $entries = @()
    if ($current) { $entries = $current -split ';' }
    $newEntries = Merge-PathEntries -Entries $entries -Directory $Directory
    $new = $newEntries -join ';'

    if ($new -ne $current) {
        [Environment]::SetEnvironmentVariable('Path', $new, 'User')
        Write-Info "PATH de usuario actualizado; $Directory queda primero para que ani-cli use esta instalación."
    } else {
        Write-Info "PATH de usuario ya contiene: $Directory"
    }

    # Update only this process. Other terminals see the change after reopening.
    $processEntries = @()
    if ($env:Path) { $processEntries = $env:Path -split ';' }
    $env:Path = (Merge-PathEntries -Entries $processEntries -Directory $Directory) -join ';'
}

function Test-CommandExists([string]$name) {
    return [bool](Get-Command $name -ErrorAction SilentlyContinue)
}

function Find-Bash {
    $bashCandidates = @()
    if ($env:ANI_CLI_SH) { $bashCandidates += $env:ANI_CLI_SH }
    if ($env:GIT_INSTALL_ROOT) {
        $bashCandidates += (Join-Path $env:GIT_INSTALL_ROOT 'bin\bash.exe')
        $bashCandidates += (Join-Path $env:GIT_INSTALL_ROOT 'usr\bin\bash.exe')
    }
    if ($env:SCOOP) {
        $bashCandidates += (Join-Path $env:SCOOP 'apps\git\current\bin\bash.exe')
        $bashCandidates += (Join-Path $env:SCOOP 'apps\msys2\current\usr\bin\bash.exe')
        $bashCandidates += (Join-Path $env:SCOOP 'shims\bash.exe')
        $bashCandidates += (Join-Path $env:SCOOP 'shims\sh.exe')
    }
    if ($env:USERPROFILE) {
        $bashCandidates += (Join-Path $env:USERPROFILE 'scoop\apps\git\current\bin\bash.exe')
        $bashCandidates += (Join-Path $env:USERPROFILE 'scoop\apps\msys2\current\usr\bin\bash.exe')
    }
    if ($env:SCOOP_GLOBAL) {
        $bashCandidates += (Join-Path $env:SCOOP_GLOBAL 'apps\git\current\bin\bash.exe')
    }
    if ($env:ProgramData) {
        $bashCandidates += (Join-Path $env:ProgramData 'scoop\apps\git\current\bin\bash.exe')
    }
    if ($env:ProgramFiles) {
        $bashCandidates += (Join-Path $env:ProgramFiles 'Git\bin\bash.exe')
        $bashCandidates += (Join-Path $env:ProgramFiles 'Git\usr\bin\bash.exe')
    }
    if (${env:ProgramFiles(x86)}) {
        $bashCandidates += (Join-Path ${env:ProgramFiles(x86)} 'Git\bin\bash.exe')
    }
    if ($env:LOCALAPPDATA) {
        $bashCandidates += (Join-Path $env:LOCALAPPDATA 'Programs\Git\bin\bash.exe')
    }
    foreach ($name in @('bash.exe', 'sh.exe', 'busybox.exe')) {
        $cmd = Get-Command $name -ErrorAction SilentlyContinue | Select-Object -First 1
        if ($cmd) { $bashCandidates += $cmd.Source }
    }
    foreach ($candidate in $bashCandidates) {
        if ($candidate -and (Test-Path -LiteralPath $candidate)) { return $candidate }
    }
    return $null
}

function Check-RuntimeDeps {
    if (-not (Find-Bash)) {
        Write-Warn "No se encontró Git Bash ni MSYS2. ani-cli-core es un script POSIX y requiere bash."
        Write-Warn "Instálalo con: winget install --id Git.Git -e  (o scoop install git)"
    }

    $missing = @()
    foreach ($dep in @('curl.exe', 'fzf')) {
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

function Install-AniCliFromDir {
    param(
        [string]$SourceDir,
        [string]$BinDir,
        [string]$LibDir,
        [string]$UpdateBaseUrl
    )

    $coreSrc = Join-Path $SourceDir 'ani-cli-core'
    $ps1Src = Join-Path $SourceDir 'ani-cli.ps1'
    $cmdSrc = Join-Path $SourceDir 'ani-cli.cmd'

    foreach ($path in @($coreSrc, $ps1Src, $cmdSrc)) {
        if (-not (Test-Path -LiteralPath $path)) { Fail "Falta el archivo de instalación: $path" }
    }

    Verify-TextFile $coreSrc '^#!/bin/sh' 'ani-cli-core shell script'
    Verify-TextFile $coreSrc 'version_number=' 'ani-cli-core version'
    Verify-TextFile $ps1Src 'ANI_CLI_WINDOWS' 'ani-cli.ps1 launcher'
    Verify-TextFile $cmdSrc '-ExecutionPolicy Bypass' 'ani-cli.cmd launcher'

    # Bake the official update URL without changing line endings or adding a BOM.
    $coreContent = Get-Content -LiteralPath $coreSrc -Raw -Encoding UTF8
    if ($coreContent -match '__ANI_CLI_DEFAULT_UPDATE_URL__') {
        $coreContent = $coreContent.Replace('__ANI_CLI_DEFAULT_UPDATE_URL__', "$UpdateBaseUrl/ani-cli-core")
        $utf8NoBom = [System.Text.UTF8Encoding]::new($false)
        [System.IO.File]::WriteAllText($coreSrc, $coreContent, $utf8NoBom)
    }

    if ((Test-Path -LiteralPath (Join-Path $BinDir 'ani-cli.cmd')) -or (Test-Path -LiteralPath (Join-Path $LibDir 'ani-cli-core'))) {
        Write-Info "Instalación existente detectada; se actualizarán los archivos sin borrar datos del usuario."
    }

    # PowerShell resolves ani-cli.ps1 before ani-cli.cmd in the same directory.
    # Keep bin\ani-cli.ps1 out of PATH so `ani-cli` always reaches the .cmd
    # launcher, which works even when script execution is restricted.
    $legacyPs1 = Join-Path $BinDir 'ani-cli.ps1'
    if (Test-Path -LiteralPath $legacyPs1) {
        Remove-Item -LiteralPath $legacyPs1 -Force
        Write-Info "Se retiró el lanzador antiguo bin\ani-cli.ps1 para que ani-cli use ani-cli.cmd."
    }

    Install-Atomically $coreSrc (Join-Path $LibDir 'ani-cli-core')
    Install-Atomically $ps1Src (Join-Path $LibDir 'ani-cli.ps1')
    Install-Atomically $coreSrc (Join-Path $BinDir 'ani-cli-core')
    Install-Atomically $ps1Src (Join-Path $BinDir 'ani-cli-launcher.ps1')
    Install-Atomically $cmdSrc (Join-Path $BinDir 'ani-cli.cmd')
}

function Invoke-Installer {
    $platform = Get-Platform
    $baseUrl = Get-BaseUrl
    Assert-HttpsUrl $baseUrl
    $dirs = Get-InstallDirs

    Write-Info "ani-cli installer (Windows)"
    Write-Info "Plataforma: windows/$($platform.Arch)"
    Write-Info "Origen:  $baseUrl"
    Write-Info "Bin:     $($dirs.Bin)"
    Write-Info "Lib:     $($dirs.Lib)"
    Write-Info "Instalación por usuario; no se requieren permisos de administrador."
    Write-Info ""

    $tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ani-cli-install-" + [System.Guid]::NewGuid().ToString('N'))
    New-Item -ItemType Directory -Force -Path $tmp | Out-Null
    try {
        Download-File "$baseUrl/ani-cli-core" (Join-Path $tmp 'ani-cli-core')
        Download-File "$baseUrl/ani-cli.ps1" (Join-Path $tmp 'ani-cli.ps1')
        Download-File "$baseUrl/ani-cli.cmd" (Join-Path $tmp 'ani-cli.cmd')

        Ensure-Dir $dirs.Bin
        Ensure-Dir $dirs.Lib
        Install-AniCliFromDir -SourceDir $tmp -BinDir $dirs.Bin -LibDir $dirs.Lib -UpdateBaseUrl $baseUrl

        if ($NoPath) {
            Write-Warn "No se modificó el PATH. Añade manualmente: $($dirs.Bin)"
        } else {
            Add-ToUserPath $dirs.Bin | Out-Null
        }
        if (-not $SkipDeps) { Check-RuntimeDeps }

        Write-Info ""
        Write-Info "Instalación completada."
        Write-Info "Prueba con: ani-cli --version"
        Write-Info "Si acabas de modificar PATH, abre una terminal nueva."
    } finally {
        Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
    }
}

if (-not $env:ANI_CLI_INSTALL_TEST) {
    try {
        Invoke-Installer
    } catch {
        [Console]::Error.WriteLine("Error: $($_.Exception.Message)")
        exit 1
    }
}
