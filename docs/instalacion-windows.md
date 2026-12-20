# Notas de Windows

La instalación se hace con el comando de PowerShell de la sección **Instalación** del [README](../README.md). Este documento resume solo lo específico de Windows.

## Requisitos

- Git for Windows (proporciona `bash.exe`) o MSYS2. Los lanzadores detectan `bash.exe`/`sh.exe`; puedes indicar otro runtime con `ANI_CLI_SH`.
- `curl.exe` (incluido en Windows 10+) y `fzf`.
- `mpv` (recomendado) o `vlc`. Opcionales: `ffmpeg` y `aria2`.

## Cómo funciona

El instalador descarga `ani-cli-core`, `ani-cli.ps1` y `ani-cli.cmd` desde la URL HTTPS oficial, los valida e instala en `%LOCALAPPDATA%\Programs\ani-cli\bin` y `...\lib`. No requiere administrador ni borra datos existentes del usuario.

En `bin` deja `ani-cli.cmd` (y `ani-cli-launcher.ps1` como apoyo). El archivo `ani-cli.ps1` se guarda en `lib`, no en `bin`, porque PowerShell prefiere `.ps1` sobre `.cmd` en el mismo directorio del PATH. Así `ani-cli` siempre llega al lanzador `.cmd`, que aplica `-ExecutionPolicy Bypass` solo a su proceso.

Deja `ani-cli.cmd` primero en el PATH de usuario si hace falta, sin duplicar entradas. Desde PowerShell o CMD se usa directamente:

```powershell
ani-cli --version
ani-cli "one piece"
```

No hace falta escribir `ani-cli.ps1`.

## Política de ejecución de PowerShell

`ani-cli.cmd` invoca `ani-cli.ps1` con:

```text
powershell.exe -NoProfile -ExecutionPolicy Bypass -File ani-cli.ps1 ...
```

`-ExecutionPolicy Bypass` se aplica solo a ese proceso hijo; no modifica la política del sistema ni la del usuario. Por eso `ani-cli` funciona aunque los `.ps1` estén bloqueados por la política `Restricted`. No hace falta ejecutar `Set-ExecutionPolicy` ni pedir permisos de administrador.

Si una política de grupo corporativa bloquea incluso `-ExecutionPolicy Bypass`, el lanzador no puede anularla; consulta al administrador en lugar de cambiar la política global.

## Solución de problemas

- **`ani-cli` no se reconoce:** abre una terminal nueva para cargar el PATH. Comprueba que `%LOCALAPPDATA%\Programs\ani-cli\bin` esté en el PATH de usuario.
- **"ani-cli necesita un shell POSIX..."**: instala Git for Windows (`winget install --id Git.Git -e`) o MSYS2, o define `ANI_CLI_SH` con la ruta a `bash.exe`.
- **Falta `fzf` o un reproductor:** instálalos y vuelve a ejecutar el instalador.
- **Error de descarga:** el instalador usa HTTPS y `curl.exe`; revisa la conexión o ejecuta de nuevo el comando de instalación.
- **Actualizar:** `ani-cli -U` o vuelve a ejecutar el comando de instalación.
- **Desinstalar:** borra `%LOCALAPPDATA%\Programs\ani-cli` y, si quieres, quita su carpeta `bin` del PATH de usuario. Los datos de versiones anteriores en `%LOCALAPPDATA%\ani-cli` no se eliminan automáticamente; la versión actual ya no usa ese historial, pero puedes borrarlo manualmente si lo deseas.

## Limitaciones conocidas

- No hay binario nativo PowerShell/CMD del núcleo: se requiere bash POSIX.
- `-l/--logview` no está implementado para Windows.
- La actualización automática usa Scoop cuando la instalación viene de Scoop; en instalación manual usa la URL oficial guardada al instalar.
