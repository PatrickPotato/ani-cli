#!/bin/sh
# ani-cli installer (Linux/macOS)
# Review before running:
#   curl -fsSL "<BASE_URL>/install.sh" -o install.sh
#   less install.sh
#   sh install.sh
#
# One-line install:
#   curl -fsSL "<BASE_URL>/install.sh" | sh
#
# Configurable via environment variables:
#   ANI_CLI_INSTALL_BASE_URL  Base URL hosting ani-cli-core, ani-cli, ani-cli.1 (no trailing slash)
#   ANI_CLI_INSTALL_REF       Git ref used with the default GitHub raw base (default: main)
#   ANI_CLI_INSTALL_REPO      GitHub owner/repo used with default base (default: PatrickPotato/ani-cli)
#   ANI_CLI_INSTALL_DIR       Bin directory (default: /usr/local/bin if root, else ~/.local/bin)
#   ANI_CLI_INSTALL_LIB_DIR   Library directory for ani-cli-core (default: <prefix>/libexec/ani-cli)
#   ANI_CLI_INSTALL_MAN_DIR   Man directory (default: <prefix>/share/man/man1)
#   ANI_CLI_INSTALL_MODE      "system" or "user" (auto-detected when unset)
#   ANI_CLI_INSTALL_PROFILE   Shell profile to update when PATH needs a new entry
#   ANI_CLI_INSTALL_NO_PATH   Set to 1 to skip editing the shell profile
#   ANI_CLI_INSTALL_SKIP_DEPS Set to 1 to skip runtime dependency warnings
#
# The installer never deletes existing user data/configuration and never runs sudo.
# A system install only happens when the script is already running as root.

set -eu

APP_NAME="ani-cli"
CORE_NAME="ani-cli-core"
MAN_NAME="ani-cli.1"

DEFAULT_REPO="${ANI_CLI_INSTALL_REPO:-PatrickPotato/ani-cli}"
DEFAULT_REF="${ANI_CLI_INSTALL_REF:-main}"
DEFAULT_BASE_URL="https://raw.githubusercontent.com/${DEFAULT_REPO}/${DEFAULT_REF}"
BASE_URL="${ANI_CLI_INSTALL_BASE_URL:-$DEFAULT_BASE_URL}"

PATH_MARKER_BEGIN="# >>> ani-cli installer >>>"
PATH_MARKER_END="# <<< ani-cli installer <<<"

log() { printf '%s\n' "$*" >&2; }
die() { log "Error: $*"; exit 1; }
warn() { log "Aviso: $*"; }

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "No se encontró '$1'. Instálalo e intenta de nuevo."
}

http_get() {
    url="$1"
    out="$2"
    rm -f "$out"
    if command -v curl >/dev/null 2>&1; then
        if ! curl -fsSL --proto '=https' --proto-redir '=https' --tlsv1.2 \
            --connect-timeout 20 --max-time 300 "$url" -o "$out"; then
            rm -f "$out"
            return 1
        fi
    elif command -v wget >/dev/null 2>&1; then
        if ! wget -q --https-only --timeout=300 -O "$out" "$url"; then
            rm -f "$out"
            return 1
        fi
    else
        die "Se necesita curl o wget para descargar."
    fi
    [ -s "$out" ] || {
        rm -f "$out"
        return 1
    }
    return 0
}

checksum_verify() {
    file="$1"
    expected="$2"
    [ -n "$expected" ] || return 0
    if command -v sha256sum >/dev/null 2>&1; then
        actual="$(sha256sum "$file" | awk '{print $1}')"
    elif command -v shasum >/dev/null 2>&1; then
        actual="$(shasum -a 256 "$file" | awk '{print $1}')"
    else
        warn "No hay sha256sum/shasum; no se pudo verificar el checksum de $(basename "$file")."
        return 0
    fi
    [ "$actual" = "$expected" ] || die "Checksum inválido para $(basename "$file"). Esperado: $expected Actual: $actual"
}

mkp() {
    dir="$1"
    [ -d "$dir" ] && return 0
    mkdir -p "$dir" 2>/dev/null
}

detect_mode() {
    if [ -n "${ANI_CLI_INSTALL_MODE:-}" ]; then
        printf '%s\n' "$ANI_CLI_INSTALL_MODE"
        return
    fi
    if [ -n "${ANI_CLI_INSTALL_DIR:-}" ]; then
        printf '%s\n' "custom"
        return
    fi
    if [ "$(id -u)" -eq 0 ]; then
        printf '%s\n' "system"
        return
    fi
    # Prefer a user install by default to avoid sudo.
    printf '%s\n' "user"
}

choose_dirs() {
    INSTALL_MODE="$(detect_mode)"
    case "$INSTALL_MODE" in
        system)
            if [ "$(id -u)" -ne 0 ]; then
                die "La instalación de sistema requiere root. Ejecuta con sudo o usa el modo usuario."
            fi
            BIN_DIR="${ANI_CLI_INSTALL_DIR:-/usr/local/bin}"
            LIB_DIR="${ANI_CLI_INSTALL_LIB_DIR:-/usr/local/libexec/ani-cli}"
            MAN_DIR="${ANI_CLI_INSTALL_MAN_DIR:-/usr/local/share/man/man1}"
            ;;
        user|custom)
            BIN_DIR="${ANI_CLI_INSTALL_DIR:-$HOME/.local/bin}"
            LIB_DIR="${ANI_CLI_INSTALL_LIB_DIR:-$HOME/.local/libexec/ani-cli}"
            MAN_DIR="${ANI_CLI_INSTALL_MAN_DIR:-$HOME/.local/share/man/man1}"
            ;;
        *)
            die "ANI_CLI_INSTALL_MODE inválido: $INSTALL_MODE (usa system o user)"
            ;;
    esac
}

detect_platform() {
    raw_os="${ANI_CLI_INSTALL_OS:-$(uname -s 2>/dev/null || printf 'unknown')}"
    raw_arch="${ANI_CLI_INSTALL_ARCH:-$(uname -m 2>/dev/null || printf 'unknown')}"

    case "$raw_os" in
        Linux|linux) OS="linux" ;;
        Darwin|darwin) OS="macos" ;;
        MINGW*|MSYS*|CYGWIN*)
            die "Este instalador es para Linux/macOS. En Windows usa install.ps1 desde PowerShell."
            ;;
        *)
            die "Sistema no compatible: $raw_os. Usa Linux, macOS o el instalador de Windows."
            ;;
    esac

    case "$raw_arch" in
        x86_64|amd64|x64) ARCH="x86_64" ;;
        arm64|aarch64) ARCH="arm64" ;;
        i386|i686|x86) ARCH="x86" ;;
        armv7*|armv6*|arm) ARCH="arm" ;;
        *)
            ARCH="$raw_arch"
            warn "Arquitectura no probada: $raw_arch. Se intentará instalar de todos modos."
            ;;
    esac
    log "Plataforma detectada: $OS/$ARCH"
}

check_deps() {
    [ "${ANI_CLI_INSTALL_SKIP_DEPS:-0}" = "1" ] && return 0
    missing=""
    for dep in curl sed grep awk; do
        command -v "$dep" >/dev/null 2>&1 || missing="$missing $dep"
    done
    command -v fzf >/dev/null 2>&1 || missing="$missing fzf"
    if command -v mpv >/dev/null 2>&1 || command -v vlc >/dev/null 2>&1 || command -v iina >/dev/null 2>&1; then
        :
    else
        warn "No se encontró mpv/vlc/iina. Instala un reproductor antes de usar ani-cli."
    fi
    if [ -n "$missing" ]; then
        warn "Faltan dependencias:${missing}. ani-cli puede no funcionar hasta instalarlas."
    fi
}

install_file() {
    src="$1"
    dest="$2"
    mode="$3"
    tmp="${dest}.tmp.$$"
    if ! cp "$src" "$tmp"; then
        rm -f "$tmp"
        die "No se pudo copiar $src a $tmp"
    fi
    if ! chmod "$mode" "$tmp"; then
        rm -f "$tmp"
        die "No se pudo aplicar permisos a $tmp"
    fi
    if ! mv -f "$tmp" "$dest"; then
        rm -f "$tmp"
        die "No se pudo mover $tmp a $dest"
    fi
}

path_has() {
    case ":$PATH:" in
        *":$1:"*) return 0 ;;
        *) return 1 ;;
    esac
}

strip_path_block() {
    file="$1"
    tmp="$file.ani-cli.$$"
    awk -v start="$PATH_MARKER_BEGIN" -v end="$PATH_MARKER_END" '
        $0 == start { skip = 1; next }
        $0 == end { skip = 0; next }
        !skip { print }
    ' "$file" >"$tmp" || {
        rm -f "$tmp"
        return 1
    }
    cat "$tmp" >"$file"
    rm -f "$tmp"
}

ensure_path() {
    if path_has "$BIN_DIR"; then
        return 0
    fi
    if [ "$INSTALL_MODE" = "system" ]; then
        warn "$BIN_DIR no está en PATH. Añádelo manualmente si tu sistema no lo incluye."
        return 0
    fi
    if [ "${ANI_CLI_INSTALL_NO_PATH:-0}" = "1" ]; then
        warn "$BIN_DIR no está en PATH. Añádelo manualmente: export PATH=\"$BIN_DIR:\$PATH\""
        return 0
    fi

    profile="${ANI_CLI_INSTALL_PROFILE:-}"
    path_line=""
    if [ -z "$profile" ]; then
        shell_name="${SHELL##*/}"
        case "$shell_name" in
            zsh)
                profile="${ZDOTDIR:-$HOME}/.zshrc"
                ;;
            fish)
                profile="${XDG_CONFIG_HOME:-$HOME/.config}/fish/config.fish"
                path_line="fish_add_path \"$BIN_DIR\""
                ;;
            bash)
                profile="$HOME/.bashrc"
                ;;
            *)
                profile="$HOME/.profile"
                ;;
        esac
    fi
    [ -n "$path_line" ] || path_line="case \":\$PATH:\" in *\":$BIN_DIR:\"*) ;; *) export PATH=\"$BIN_DIR:\$PATH\" ;; esac"

    profile_dir="$(dirname "$profile")"
    if ! mkdir -p "$profile_dir" 2>/dev/null; then
        warn "No se pudo crear $profile_dir; añade $BIN_DIR al PATH manualmente."
        return 0
    fi
    [ -f "$profile" ] || : >"$profile"

    if grep -Fq "$PATH_MARKER_BEGIN" "$profile" 2>/dev/null; then
        strip_path_block "$profile" || {
            warn "No se pudo actualizar $profile; añade $BIN_DIR al PATH manualmente."
            return 0
        }
    fi

    if {
        printf '\n%s\n' "$PATH_MARKER_BEGIN"
        printf '%s\n' "$path_line"
        printf '%s\n' "$PATH_MARKER_END"
    } >>"$profile" 2>/dev/null; then
        log "Se añadió $BIN_DIR a PATH en $profile (abre una terminal nueva)."
    else
        warn "No se pudo escribir en $profile; añade $BIN_DIR al PATH manualmente."
    fi
}

main() {
    need_cmd uname
    need_cmd mktemp
    need_cmd chmod
    need_cmd mv
    need_cmd cp
    need_cmd mkdir
    need_cmd dirname

    detect_platform
    choose_dirs

    case "$BASE_URL" in
        https://*) ;;
        *) die "ANI_CLI_INSTALL_BASE_URL debe usar HTTPS: $BASE_URL" ;;
    esac

    log "Origen de instalación: $BASE_URL"
    log "Destino: bin=$BIN_DIR lib=$LIB_DIR man=$MAN_DIR"
    if [ "$INSTALL_MODE" = "system" ]; then
        log "Modo sistema: se escribirán archivos en rutas del sistema. No se pedirá sudo automáticamente."
    else
        log "Modo usuario: no se requieren permisos de administrador."
    fi

    if ! mkp "$BIN_DIR"; then
        die "No se pudo crear $BIN_DIR. Elige ANI_CLI_INSTALL_DIR a una ruta escribible."
    fi
    if ! mkp "$LIB_DIR"; then
        die "No se pudo crear $LIB_DIR. Elige ANI_CLI_INSTALL_LIB_DIR a una ruta escribible."
    fi
    if ! mkp "$MAN_DIR"; then
        warn "No se pudo crear $MAN_DIR; se omitirá la página man."
        MAN_DIR=""
    fi

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/ani-cli-install.XXXXXX")" || die "No se pudo crear un directorio temporal."
    trap 'rm -rf "$tmpdir"' EXIT INT TERM HUP

    core_url="$BASE_URL/$CORE_NAME"
    launcher_url="$BASE_URL/$APP_NAME"
    man_url="$BASE_URL/$MAN_NAME"

    log "Descargando $core_url"
    http_get "$core_url" "$tmpdir/$CORE_NAME" || die "No se pudo descargar $core_url"
    log "Descargando $launcher_url"
    http_get "$launcher_url" "$tmpdir/$APP_NAME" || die "No se pudo descargar $launcher_url"
    if [ -n "$MAN_DIR" ]; then
        log "Descargando $man_url"
        if ! http_get "$man_url" "$tmpdir/$MAN_NAME"; then
            warn "No se pudo descargar la página man; se omite."
            MAN_DIR=""
        fi
    fi

    # Basic validation before touching the install directories.
    [ -s "$tmpdir/$CORE_NAME" ] || die "Descarga vacía: $CORE_NAME"
    [ -s "$tmpdir/$APP_NAME" ] || die "Descarga vacía: $APP_NAME"
    head -n 1 "$tmpdir/$CORE_NAME" | grep -q '^#!/bin/sh' || die "$CORE_NAME no parece un script shell válido."
    head -n 1 "$tmpdir/$APP_NAME" | grep -q '^#!/bin/sh' || die "$APP_NAME no parece un script shell válido."
    grep -q 'version_number=' "$tmpdir/$CORE_NAME" || die "$CORE_NAME no contiene version_number."

    # Bake the source base URL as default update URL when placeholder is present.
    if grep -q '__ANI_CLI_DEFAULT_UPDATE_URL__' "$tmpdir/$CORE_NAME"; then
        sed "s|__ANI_CLI_DEFAULT_UPDATE_URL__|${BASE_URL}/${CORE_NAME}|g" "$tmpdir/$CORE_NAME" >"$tmpdir/${CORE_NAME}.patched"
        mv "$tmpdir/${CORE_NAME}.patched" "$tmpdir/$CORE_NAME"
    fi

    # Optional checksums (user-provided per-file or via checksums file).
    if [ -n "${ANI_CLI_INSTALL_SHA256_URL:-}" ]; then
        case "$ANI_CLI_INSTALL_SHA256_URL" in
            https://*) ;;
            *) die "ANI_CLI_INSTALL_SHA256_URL debe usar HTTPS" ;;
        esac
        log "Descargando checksums: $ANI_CLI_INSTALL_SHA256_URL"
        http_get "$ANI_CLI_INSTALL_SHA256_URL" "$tmpdir/SHA256SUMS" || die "No se pudieron descargar los checksums."
        for f in "$CORE_NAME" "$APP_NAME" "$MAN_NAME"; do
            if [ -f "$tmpdir/$f" ]; then
                expected="$(awk -v n="$f" '$2==n || $2=="*"n {print $1; exit}' "$tmpdir/SHA256SUMS")"
                [ -n "$expected" ] && checksum_verify "$tmpdir/$f" "$expected"
            fi
        done
    fi
    checksum_verify "$tmpdir/$CORE_NAME" "${ANI_CLI_SHA256_CORE:-}"
    checksum_verify "$tmpdir/$APP_NAME" "${ANI_CLI_SHA256_LAUNCHER:-}"
    checksum_verify "$tmpdir/$MAN_NAME" "${ANI_CLI_SHA256_MAN:-}"

    if [ -f "$BIN_DIR/$APP_NAME" ] || [ -f "$LIB_DIR/$CORE_NAME" ]; then
        log "Instalación existente detectada; se actualizarán los archivos sin borrar datos del usuario."
    fi

    install_file "$tmpdir/$CORE_NAME" "$LIB_DIR/$CORE_NAME" 755
    install_file "$tmpdir/$APP_NAME" "$BIN_DIR/$APP_NAME" 755
    if [ -n "$MAN_DIR" ] && [ -f "$tmpdir/$MAN_NAME" ]; then
        install_file "$tmpdir/$MAN_NAME" "$MAN_DIR/$MAN_NAME" 644
    fi

    ensure_path
    check_deps

    log ""
    log "ani-cli instalado correctamente."
    log "Binario: $BIN_DIR/$APP_NAME"
    log "Core:    $LIB_DIR/$CORE_NAME"
    if path_has "$BIN_DIR"; then
        log "Comprueba con: $APP_NAME --version"
    else
        warn "Abre una terminal nueva o añade $BIN_DIR al PATH antes de ejecutar $APP_NAME."
    fi
}

main "$@"
