# Offline/isolated tests for install.ps1 and the Windows launcher.
# Run from the repository root in Windows PowerShell:
#   powershell -NoProfile -ExecutionPolicy Bypass -File .\tests\install-windows.ps1
$ErrorActionPreference = 'Stop'

$repoDir = Split-Path -Parent $PSScriptRoot
$env:ANI_CLI_INSTALL_TEST = '1'
. (Join-Path $repoDir 'install.ps1')

function Assert-True {
    param([bool]$Condition, [string]$Message)
    if (-not $Condition) { throw "FAIL: $Message" }
}

function Assert-Equal {
    param([string]$Expected, [string]$Actual, [string]$Message)
    if ($Expected -ne $Actual) {
        throw "FAIL: $Message (esperado: '$Expected', actual: '$Actual')"
    }
}

$tmp = Join-Path ([System.IO.Path]::GetTempPath()) ("ani-cli-installer-test-" + [System.Guid]::NewGuid().ToString('N'))
New-Item -ItemType Directory -Force -Path $tmp | Out-Null

$savedEnv = @{}
$savedPath = $env:Path
foreach ($name in @('ANI_CLI_INSTALL_OS', 'ANI_CLI_INSTALL_ARCH', 'ANI_CLI_INSTALL_BASE_URL', 'ANI_CLI_TEST_BIN', 'ANI_CLI_TEST_LIB')) {
    $savedEnv[$name] = [Environment]::GetEnvironmentVariable($name, 'Process')
}

try {
    # OS and architecture detection.
    $env:ANI_CLI_INSTALL_OS = 'Windows'
    $env:ANI_CLI_INSTALL_ARCH = 'AMD64'
    $platform = Get-Platform
    Assert-Equal 'windows' $platform.Os 'Get-Platform no detectó Windows'
    Assert-Equal 'x86_64' $platform.Arch 'AMD64 no se normalizó a x86_64'

    $env:ANI_CLI_INSTALL_ARCH = 'ARM64'
    Assert-Equal 'arm64' (Get-Platform).Arch 'ARM64 no se normalizó a arm64'

    $env:ANI_CLI_INSTALL_ARCH = 'x86'
    Assert-Equal 'x86' (Get-Platform).Arch 'x86 no se normalizó a x86'

    Remove-Item Env:ANI_CLI_INSTALL_OS -ErrorAction SilentlyContinue
    Remove-Item Env:ANI_CLI_INSTALL_ARCH -ErrorAction SilentlyContinue

    # Default official source and HTTPS enforcement.
    Remove-Item Env:ANI_CLI_INSTALL_BASE_URL -ErrorAction SilentlyContinue
    Assert-Equal 'https://raw.githubusercontent.com/PatrickPotato/ani-cli/main' (Get-BaseUrl) 'URL oficial por defecto inesperada'
    $httpsRejected = $false
    try { Assert-HttpsUrl 'http://example.invalid/install.ps1' } catch { $httpsRejected = $true }
    Assert-True $httpsRejected 'Assert-HttpsUrl aceptó HTTP'

    # Failed download: no file left behind.
    $failedDownload = Join-Path $tmp 'failed-download'
    $downloadFailed = $false
    try {
        Download-File 'https://127.0.0.1:1/ani-cli-core' $failedDownload
    } catch {
        $downloadFailed = $true
    }
    Assert-True $downloadFailed 'Download-File no falló ante una conexión rechazada'
    Assert-True (-not (Test-Path -LiteralPath $failedDownload)) 'Download-File dejó un archivo parcial'

    # Repeated install from a local fixture: no duplicate files, update URL baked.
    $src = Join-Path $tmp 'src'
    $bin = Join-Path $tmp 'bin'
    $lib = Join-Path $tmp 'lib'
    New-Item -ItemType Directory -Force -Path $src, $bin, $lib | Out-Null
    Copy-Item (Join-Path $repoDir 'ani-cli-core') (Join-Path $src 'ani-cli-core')
    Copy-Item (Join-Path $repoDir 'ani-cli.ps1') (Join-Path $src 'ani-cli.ps1')
    Copy-Item (Join-Path $repoDir 'ani-cli.cmd') (Join-Path $src 'ani-cli.cmd')
    Set-Content -LiteralPath (Join-Path $bin 'ani-cli.ps1') -Value '# lanzador antiguo'

    Install-AniCliFromDir -SourceDir $src -BinDir $bin -LibDir $lib -UpdateBaseUrl 'https://example.invalid/ani-cli'
    Install-AniCliFromDir -SourceDir $src -BinDir $bin -LibDir $lib -UpdateBaseUrl 'https://example.invalid/ani-cli'

    foreach ($file in @('ani-cli-core', 'ani-cli-launcher.ps1', 'ani-cli.cmd')) {
        Assert-True (Test-Path -LiteralPath (Join-Path $bin $file)) "Falta $file en bin tras reinstalar"
    }
    Assert-True (-not (Test-Path -LiteralPath (Join-Path $bin 'ani-cli.ps1'))) 'bin\ani-cli.ps1 no debe existir: taparía a ani-cli.cmd en PowerShell'
    Assert-True (Test-Path -LiteralPath (Join-Path $lib 'ani-cli-core')) 'Falta ani-cli-core en lib'
    Assert-True (Test-Path -LiteralPath (Join-Path $lib 'ani-cli.ps1')) 'Falta ani-cli.ps1 en lib'
    $binFiles = @(Get-ChildItem -LiteralPath $bin -File)
    Assert-Equal '3' "$($binFiles.Count)" 'La reinstalación dejó archivos duplicados en bin'

    $core = Get-Content -LiteralPath (Join-Path $bin 'ani-cli-core') -Raw -Encoding UTF8
    Assert-True ($core -notmatch '__ANI_CLI_DEFAULT_UPDATE_URL__') 'El placeholder de actualización no se reemplazó'
    Assert-True ($core -match [regex]::Escape('https://example.invalid/ani-cli/ani-cli-core')) 'La URL de actualización no se guardó'

    # PATH merge: target first, one entry, case-insensitive, idempotent.
    $merged = @(Merge-PathEntries -Entries @('C:\Old', 'C:\ani-cli', 'C:\ani-cli\') -Directory 'C:\ani-cli')
    Assert-Equal 'C:\ani-cli' $merged[0] 'La carpeta de ani-cli no quedó primera en PATH'
    Assert-Equal '2' "$($merged.Count)" 'Merge-PathEntries duplicó la carpeta de ani-cli'
    $again = @(Merge-PathEntries -Entries $merged -Directory 'C:\ani-cli')
    Assert-Equal ($merged -join ';') ($again -join ';') 'Merge-PathEntries no es idempotente'
    $caseMerged = @(Merge-PathEntries -Entries @('c:\ANI-CLI', 'C:\Other') -Directory 'C:\ani-cli')
    Assert-Equal '2' "$($caseMerged.Count)" 'Merge-PathEntries no deduplicó sin distinguir mayúsculas'

    # The launcher must work when scripts are blocked by execution policy.
    # The child process uses Restricted; ani-cli.cmd uses Bypass only for its
    # own PowerShell child. No machine/user policy is changed.
    $env:ANI_CLI_TEST_BIN = $bin
    $env:ANI_CLI_TEST_LIB = $lib
    $restrictedScript = @'
$ErrorActionPreference = 'Stop'
$bin = $env:ANI_CLI_TEST_BIN
$lib = $env:ANI_CLI_TEST_LIB
$env:Path = "$bin;$env:Path"
$blocked = $false
try { & (Join-Path $lib 'ani-cli.ps1') -V | Out-Null } catch { $blocked = $true }
if (-not $blocked) { [Console]::Error.WriteLine('FAIL: la política Restricted no bloqueó ani-cli.ps1'); exit 2 }
$output = & ani-cli -V
if ($LASTEXITCODE -ne 0) { exit $LASTEXITCODE }
$output
'@
    $encodedScript = [Convert]::ToBase64String([System.Text.Encoding]::Unicode.GetBytes($restrictedScript))
    $output = & powershell.exe -NoProfile -ExecutionPolicy Restricted -EncodedCommand $encodedScript
    Assert-Equal '0' "$LASTEXITCODE" 'ani-cli no funcionó con la política de ejecución Restricted'
    Assert-Equal '3.0.10' (($output | Select-Object -First 1).ToString()) 'ani-cli no devolvió la versión esperada'

    Write-Host 'Pruebas de install.ps1: OK'
} finally {
    foreach ($name in $savedEnv.Keys) {
        if ($null -eq $savedEnv[$name]) {
            Remove-Item "Env:$name" -ErrorAction SilentlyContinue
        } else {
            Set-Item "Env:$name" $savedEnv[$name]
        }
    }
    Remove-Item Env:ANI_CLI_INSTALL_TEST -ErrorAction SilentlyContinue
    $env:Path = $savedPath
    Remove-Item -LiteralPath $tmp -Recurse -Force -ErrorAction SilentlyContinue
}
