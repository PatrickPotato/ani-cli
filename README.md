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

- Linux/macOS: `curl`, `sed`, `grep`, `awk`, `fzf` y `mpv` (o `vlc`/`iina`).
- Windows: Git for Windows (bash) o MSYS2, `curl.exe`, `fzf` y `mpv`/`vlc`.
- Descargas: `ffmpeg` (HLS) y/o `aria2` (enlaces directos), opcionales.
- Opcional: `rofi`/`dmenu` y `python3` para algunos enlaces de AnimeAV1.

## Instalación

Los comandos usan la ubicación oficial configurada por el proyecto (`PatrickPotato/ani-cli@main`). Instalan por usuario, sin `sudo` ni administrador.

Linux / macOS:

```sh
curl -fsSL "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.sh" | sh
```

Windows (PowerShell):

```powershell
curl.exe -fsSL "https://raw.githubusercontent.com/PatrickPotato/ani-cli/main/install.ps1" -o "$env:TEMP\ani-cli-install.ps1"; if ($LASTEXITCODE -eq 0) { powershell -NoProfile -ExecutionPolicy Bypass -File "$env:TEMP\ani-cli-install.ps1" }; Remove-Item "$env:TEMP\ani-cli-install.ps1" -ErrorAction SilentlyContinue
```

- Linux/macOS instala en `~/.local/bin`, `~/.local/libexec/ani-cli` y `~/.local/share/man/man1`; añade `~/.local/bin` a tu perfil de shell solo si falta. Para una instalación de sistema, ejecuta `ANI_CLI_INSTALL_MODE=system sudo sh install.sh` tras revisar el script.
- Windows instala en `%LOCALAPPDATA%\Programs\ani-cli` y deja `ani-cli.cmd` primero en tu PATH de usuario si hace falta. Ejecuta `ani-cli` directamente; no escribas `ani-cli.ps1`. El lanzador aplica `-ExecutionPolicy Bypass` solo a su proceso hijo, sin cambiar la política del sistema.
- Para revisar antes de ejecutar, descarga `install.sh` o `install.ps1` y ábrelo. Los scripts y gestores de paquetes existentes siguen disponibles.

### Actualizar

```sh
ani-cli -U
```

También puedes volver a ejecutar el comando de instalación. La actualización usa la URL oficial guardada al instalar.

### Desinstalar

Linux/macOS (instalación de usuario):

```sh
rm -f ~/.local/bin/ani-cli ~/.local/libexec/ani-cli/ani-cli-core ~/.local/share/man/man1/ani-cli.1
```

Windows (PowerShell):

```powershell
Remove-Item "$env:LOCALAPPDATA\Programs\ani-cli" -Recurse -Force
# Opcional: quita %LOCALAPPDATA%\Programs\ani-cli\bin del PATH de usuario.
```

En una instalación de sistema Linux/macOS, los mismos archivos están bajo `/usr/local` y requieren `sudo`. La desinstalación no borra historial ni configuración (`~/.local/state/ani-cli` o `%LOCALAPPDATA%\ani-cli`).

### Solución de problemas

- `ani-cli` no se encuentra: abre una terminal nueva. En Linux/macOS revisa `~/.local/bin` en `PATH`; en Windows, `%LOCALAPPDATA%\Programs\ani-cli\bin`.
- PowerShell bloquea scripts: usa el comando de instalación de arriba o `ani-cli` directamente; `ani-cli.cmd` aplica la política solo a su proceso. No cambies la política global.
- Windows sin bash: instala Git for Windows (`winget install --id Git.Git -e`) o MSYS2; puedes indicar `bash.exe`/`sh.exe` con `ANI_CLI_SH`.
- Faltan `fzf`, `mpv`/`vlc` o `curl`: instálalos y vuelve a ejecutar el instalador.
- Error de red o HTTPS: revisa la conexión; solo se descarga por HTTPS desde la URL oficial. Para usar otra fuente HTTPS: `ANI_CLI_INSTALL_BASE_URL=...`.

## Uso

```sh
ani-cli                         # buscar de forma interactiva
ani-cli "nombre del anime"      # buscar directamente
ani-cli -e 5 one piece          # ver un episodio
ani-cli -e 5-7 one piece        # ver un rango
ani-cli -c                      # continuar desde historial
ani-cli -d -e 2 "cyberpunk"     # descargar
```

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
