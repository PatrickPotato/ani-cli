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

## Instalación (Linux)

### Sistema (recomendada)

```sh
git clone <URL-DE-ESTE-REPO> ani-cli
cd ani-cli
sudo install -Dm755 ani-cli-core /usr/lib/ani-cli/ani-cli-core
sudo install -Dm755 ani-cli /usr/local/bin/ani-cli
sudo install -Dm644 ani-cli.1 /usr/local/share/man/man1/ani-cli.1
```

### Solo para tu usuario (sin sudo)

```sh
git clone <URL-DE-ESTE-REPO> ani-cli
cd ani-cli
install -Dm755 ani-cli-core "$HOME/.local/libexec/ani-cli/ani-cli-core"
install -Dm755 ani-cli "$HOME/.local/bin/ani-cli"
install -Dm644 ani-cli.1 "$HOME/.local/share/man/man1/ani-cli.1"
```

Asegúrate de que `~/.local/bin` esté en tu `PATH`.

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
