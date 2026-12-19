# Instalación en Windows

`ani-cli` en Windows usa los launchers nativos `ani-cli.cmd` (CMD) y `ani-cli.ps1` (PowerShell), pero el núcleo (`ani-cli-core`) sigue siendo un script POSIX `sh`.

## Requisitos

Obligatorios para ejecutar `ani-cli-core` hoy:
- Git for Windows (proporciona `bash.exe`) o MSYS2. Los launchers detectan `bash.exe`/`sh.exe` automáticamente; también puedes definir `ANI_CLI_SH`.
- `curl`, `sed`, `grep`, `awk` disponibles en el entorno bash (Git Bash incluye utilidades comunes; según la instalación puede faltar algo).
- `fzf` para el menú interactivo.
- Un reproductor: `mpv` (recomendado) o `vlc`.

Opcionales:
- `ffmpeg` para descargas HLS.
- `aria2` para descargas directas.

## Instalación (recomendada)

Revisa el script antes de ejecutarlo:

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.ps1" -OutFile install.ps1
Get-Content .\install.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

Una sola línea (descarga a archivo temporal y lo ejecuta):

```powershell
$f="$env:TEMP\ani-cli-install.ps1"; Invoke-WebRequest -Uri "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.ps1" -OutFile $f; powershell -NoProfile -ExecutionPolicy Bypass -File $f
```

## Verificación de procedencia

- Descarga solo desde la URL oficial que elijas (`ANI_CLI_INSTALL_BASE_URL` o la URL raw del repositorio oficial).
- Inspecciona el instalador antes de ejecutarlo (`Get-Content`, `less`, etc.).
- Si publicas checksums SHA256, el instalador POSIX puede verificarlos con `ANI_CLI_INSTALL_SHA256_URL` o variables `ANI_CLI_SHA256_*`.
- Comprueba la versión instalada: `ani-cli.cmd --version`.

## Uso

```powershell
ani-cli.cmd --version
ani-cli.cmd "one piece"
ani-cli.ps1 -c
```

## Limitaciones conocidas

- No hay binario nativo 100% PowerShell/CMD para el núcleo; se requiere bash POSIX.
- El comportamiento de algunas herramientas externas depende de cómo estén instaladas en Windows (mpv/vlc, ffmpeg, aria2).
- `-l/--logview` no está implementado para Windows.
- La actualización automática (`-U`) en modo Scoop usa PowerShell; en instalación manual descarga desde `ANI_CLI_UPDATE_URL` (HTTPS).

## Solución de problemas

- "ani-cli necesita un shell POSIX...": instala Git for Windows o define `ANI_CLI_SH`.
- "No se encontró...": instala la dependencia faltante y asegúrate de que esté en PATH.
- Si PowerShell bloquea scripts, usa `-ExecutionPolicy Bypass` solo para el instalador revisado o ajusta la política del usuario según tu entorno.
