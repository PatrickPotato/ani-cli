# ani-cli (español)

Cliente de terminal para buscar y reproducir anime desde una fuente en español, **inspirado en [ani-cli](https://github.com/pystardust/ani-cli)** (proyecto original de pystardust).

Este proyecto mantiene la idea y el flujo de uso de ani-cli, pero adapta la experiencia para hispanohablantes: **la interfaz, los menús y las opciones están en español**, ya que el ani-cli original está disponible exclusivamente en inglés. También está orientado a la fuente en español **AnimeAV1**.

> Proyecto comunitario e independiente: no está afiliado a ani-cli original ni a AnimeAV1.

## Qué hace

- Buscar anime por nombre.
- Elegir un resultado y seleccionar episodio(s).
- Reproducir o descargar episodios.
- Continuar desde el historial.
- Elegir calidad, reproductor (mpv/VLC), modo doblado cuando esté disponible, etc.

## Requisitos

- `curl`, `sed`, `grep`, `awk`
- `fzf` (menú interactivo por defecto)
- Un reproductor compatible, normalmente `mpv`

Para descargas: `ffmpeg` (HLS/m3u8) y/o `aria2` (enlaces directos).

Opcionales: `rofi`/`dmenu` (menú alternativo), `python3` (algunos enlaces de AnimeAV1), `patch` (actualización manual).

## Instalación

> Antes de ejecutar cualquier instalador, revisa su contenido. Los comandos de una sola línea descargan solo desde la URL que indiques; no uses fuentes no oficiales.

La URL base del instalador debe apuntar a una ubicación HTTPS que contenga `ani-cli`, `ani-cli-core`, `ani-cli.1` (y en Windows también `ani-cli.ps1`/`ani-cli.cmd`). Este repositorio no publica releases/URLs raw estables propias en su configuración actual; por eso el instalador usa una URL base configurable (`ANI_CLI_INSTALL_BASE_URL`) o, por defecto, la URL raw de GitHub del repo configurado (`ANI_CLI_INSTALL_REPO`, ref `ANI_CLI_INSTALL_REF`).

### Linux / macOS (instalador)

Inspeccionar y ejecutar:

```sh
curl -fsSL "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.sh" -o install.sh
less install.sh
sh install.sh
```

Una sola línea (equivalente, tras revisar la URL):

```sh
curl -fsSL "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.sh" | sh
```

Notas:
- Instala por defecto en modo usuario (`~/.local/bin` y `~/.local/libexec/ani-cli`) para no requerir `sudo`.
- Para instalación de sistema: `ANI_CLI_INSTALL_MODE=system sudo sh install.sh` (o ejecuta el script como root tras revisarlo).
- Puedes fijar el origen: `ANI_CLI_INSTALL_BASE_URL=https://... ANI_CLI_INSTALL_REF=main sh install.sh`.
- Verificación opcional de integridad: define `ANI_CLI_SHA256_CORE`, `ANI_CLI_SHA256_LAUNCHER`, `ANI_CLI_SHA256_MAN` o `ANI_CLI_INSTALL_SHA256_URL` (archivo tipo `sha256sum`).

### Linux (manual)

#### Sistema

```sh
git clone <URL-DE-ESTE-REPO> ani-cli
cd ani-cli
sudo install -Dm755 ani-cli-core /usr/lib/ani-cli/ani-cli-core
sudo install -Dm755 ani-cli /usr/local/bin/ani-cli
sudo install -Dm644 ani-cli.1 /usr/local/share/man/man1/ani-cli.1
```

#### Solo para tu usuario (sin sudo)

```sh
git clone <URL-DE-ESTE-REPO> ani-cli
cd ani-cli
install -Dm755 ani-cli-core "$HOME/.local/libexec/ani-cli/ani-cli-core"
install -Dm755 ani-cli "$HOME/.local/bin/ani-cli"
install -Dm644 ani-cli.1 "$HOME/.local/share/man/man1/ani-cli.1"
```

Asegúrate de que `~/.local/bin` esté en tu `PATH`.

### Windows (PowerShell / CMD)

Inspeccionar y ejecutar:

```powershell
Invoke-WebRequest -Uri "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.ps1" -OutFile install.ps1
Get-Content .\install.ps1
powershell -NoProfile -ExecutionPolicy Bypass -File .\install.ps1
```

Instalación de una sola línea (descarga a archivo temporal y lo ejecuta, sin pipe directo a un shell):

```powershell
$f="$env:TEMP\ani-cli-install.ps1"; Invoke-WebRequest -Uri "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.ps1" -OutFile $f; powershell -NoProfile -ExecutionPolicy Bypass -File $f
```

El instalador coloca `ani-cli.cmd`, `ani-cli.ps1` y `ani-cli-core` en `%LOCALAPPDATA%\Programs\ani-cli\bin` y añade esa carpeta al PATH de usuario.

Uso:

```powershell
ani-cli.cmd --version   # CMD
ani-cli.ps1 --version   # PowerShell
```

#### Estado del soporte en Windows

- **Comprobado en este cambio:** los launchers `.cmd`/`.ps1` arrancan desde PowerShell/CMD, reenvían argumentos y localizan `ani-cli-core`; el instalador de Windows copia archivos y configura PATH de usuario (validado por pruebas locales del script/lógica).
- **Dependencia de runtime actual:** el núcleo (`ani-cli-core`) sigue siendo un script POSIX `sh` que usa utilidades POSIX (`sed`, `awk`, `grep`, `curl`, etc.). Para ejecutarlo en Windows hoy se necesita un runtime POSIX como **Git Bash** (Git for Windows) o MSYS2. Los launchers lo detectan automáticamente (`ANI_CLI_SH` permite forzarlo).
- **No verificado como "nativo sin capa POSIX":** ejecutar la funcionalidad completa sin Git Bash/WSL/MSYS2 no es posible con la arquitectura actual. Portar el núcleo a PowerShell/cmd nativo sería un cambio grande y arriesgado; la alternativa segura aplicada aquí es instalación/lanzadores nativos de Windows + dependencia explícita de bash.
- Funcionalidades que pueden variar en Windows: selección de reproductor (`mpv.exe`/`vlc.exe`), rutas, `nohup`/`setsid` (no usados en el modo normal de Windows), `logger`/`journalctl`, y herramientas opcionales no instaladas.

### Probar sin instalar

```sh
./ani-cli
```

## Uso

```sh
ani-cli                         # buscar de forma interactiva
ani-cli "nombre del anime"      # buscar directamente
ani-cli -e 5 one piece          # ver un episodio
ani-cli -e 5-7 one piece        # ver un rango
ani-cli -c                      # continuar desde historial
ani-cli -d -e 2 "cyberpunk"     # descargar
```

### Desinstalación

Linux/macOS (instalación de usuario):

```sh
rm -f ~/.local/bin/ani-cli
rm -f ~/.local/libexec/ani-cli/ani-cli-core
rm -f ~/.local/share/man/man1/ani-cli.1
```

Linux/macOS (instalación de sistema):

```sh
sudo rm -f /usr/local/bin/ani-cli
sudo rm -f /usr/local/libexec/ani-cli/ani-cli-core
sudo rm -f /usr/local/share/man/man1/ani-cli.1
```

Windows (PowerShell):

```powershell
Remove-Item "$env:LOCALAPPDATA\Programsni-cli" -Recurse -Force
# opcional: quitar la entrada del PATH de usuario manualmente
```

La desinstalación no borra el historial/configuración del usuario (`~/.local/state/ani-cli` o `%LOCALAPPDATA%ni-cli`).

## Opciones

| Opción | Descripción |
|---|---|
| `-c`, `--continue` | Continuar desde el historial |
| `-d`, `--download` | Descargar en lugar de reproducir |
| `-D`, `--delete` | Borrar el historial |
| `-l`, `--logview` | Mostrar registros |
| `-s`, `--syncplay` | Reproducir con Syncplay |
| `-S`, `--select-nth N` | Elegir el resultado número N |
| `-q`, `--quality CALIDAD` | Indicar la calidad (ej. `720p`, `best`) |
| `-v`, `--vlc` | Usar VLC |
| `-V`, `--version` | Mostrar la versión |
| `-h`, `--help` | Mostrar la ayuda |
| `-e`, `--episode`, `-r`, `--range` | Indicar episodios (ej. `5` o `5-7`) |
| `--dub` | Preferir versión doblada cuando esté disponible |
| `--rofi`, `--dmenu` | Usar rofi o dmenu en lugar de fzf |
| `--no-detach` | Mantener mpv en primer plano |
| `--exit-after-play` | Salir al terminar la reproducción |
| `-N`, `--nextep-countdown` | Mostrar info del próximo episodio |
| `-U`, `--update` | Actualizar el script |

## Variables de entorno útiles

- `ANI_CLI_PLAYER`: reproductor (`mpv`, `vlc`, `debug`).
- `ANI_CLI_QUALITY`: calidad predeterminada (sobrescribible con `-q`).
- `ANI_CLI_MODE`: `sub` o `dub`.
- `ANI_CLI_DOWNLOAD_DIR`: carpeta de descargas (por defecto, el directorio actual).
- `ANI_CLI_HIST_DIR`: carpeta de historial.
- `ANI_CLI_EXTERNAL_MENU`: `0` fzf, `1` rofi, `2` dmenu.

Para depurar resolución de enlaces sin abrir reproductor: `ANI_CLI_PLAYER=debug ani-cli ...`

## Créditos y origen

- Inspirado en el proyecto original **[ani-cli](https://github.com/pystardust/ani-cli)** de pystardust y sus contribuidores.
- Esta adaptación se enfoca en interfaz/opciones en español y en fuentes en español.

## Licencia

Este proyecto se distribuye bajo la licencia **GPL-3.0-or-later** (ver [`LICENSE`](LICENSE)).

Eso significa que **cualquier persona puede usar, estudiar, modificar y redistribuir** este software, y también distribuir versiones modificadas, siempre respetando los términos de la GPL (mantener avisos de licencia y atribución, y compartir las modificaciones bajo la misma licencia). En resumen: uso y modificación libres para todos, con copyleft.
