#!/bin/sh
# ani-cli installer (Linux/macOS)
# Review before running:
#   curl -fsSL "<BASE_URL>/install.sh" -o install.sh
#   sh install.sh
#
# Configurable via environment variables:
#   ANI_CLI_INSTALL_BASE_URL  Base URL hosting ani-cli-core, ani-cli, ani-cli.1 (no trailing slash)
#   ANI_CLI_INSTALL_REF       Git ref used with the default GitHub raw base (default: main)
#   ANI_CLI_INSTALL_REPO      GitHub owner/repo used with default base (default: PatrickPotato/ani-cli)
#   ANI_CLI_INSTALL_DIR       Bin directory (default: /usr/local/bin if writable, else ~/.local/bin)
#   ANI_CLI_INSTALL_LIB_DIR   Library directory for ani-cli-core (default: <prefix>/libexec/ani-cli or ~/.local/libexec/ani-cli)
#   ANI_CLI_INSTALL_MAN_DIR   Man directory (default: <prefix>/share/man/man1 or ~/.local/share/man/man1)
#   ANI_CLI_INSTALL_MODE      "system" or "user" (auto-detected when unset)

set -eu

APP_NAME="ani-cli"
CORE_NAME="ani-cli-core"
MAN_NAME="ani-cli.1"

DEFAULT_REPO="${ANI_CLI_INSTALL_REPO:-PatrickPotato/ani-cli}"
DEFAULT_REF="${ANI_CLI_INSTALL_REF:-main}"
DEFAULT_BASE_URL="https://raw.githubusercontent.com/${DEFAULT_REPO}/${DEFAULT_REF}"
BASE_URL="${ANI_CLI_INSTALL_BASE_URL:-$DEFAULT_BASE_URL}"

log() { printf '%s\n' "$*" >&2; }
die() { log "Error: $*"; exit 1; }
warn() { log "Aviso: $*"; }

need_cmd() {
    command -v "$1" >/dev/null 2>&1 || die "No se encontró '$1'. Instálalo e intenta de nuevo."
}

http_get() {
    url="$1"
    out="$2"
    if command -v curl >/dev/null 2>&1; then
        curl -fsSL --proto '=https' --tlsv1.2 "$url" -o "$out"
    elif command -v wget >/dev/null 2>&1; then
        wget -q --https-only -O "$out" "$url"
    else
        die "Se necesita curl o wget para descargar."
    fi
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

is_writable_dir() {
    d="$1"
    [ -d "$d" ] && [ -w "$d" ]
}

mkp() {
    dir="$1"
    if [ -d "$dir" ]; then
        return 0
    fi
    mkdir -p "$dir" 2>/dev/null || return 1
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
    # prefer user install by default to avoid sudo
    printf '%s\n' "user"
}

choose_dirs() {
    mode="$(detect_mode)"
    case "$mode" in
        system)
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
            die "ANI_CLI_INSTALL_MODE inválido: $mode (usa system o user)"
            ;;
    esac
}

check_platform() {
    os="$(uname -s 2>/dev/null || echo unknown)"
    arch="$(uname -m 2>/dev/null || echo unknown)"
    case "$os" in
        Linux|Darwin) ;;
        MINGW*|MSYS*|CYGWIN*)
            die "Este instalador es para Linux/macOS. En Windows usa install.ps1 desde PowerShell."
            ;;
        *)
            warn "Sistema no probado: $os/$arch. Se intentará instalar de todos modos."
            ;;
    esac
    log "Plataforma detectada: $os/$arch"
}

check_deps() {
    missing=""
    for dep in curl sed grep awk; do
        command -v "$dep" >/dev/null 2>&1 || missing="$missing $dep"
    done
    # fzf is required for default UI
    command -v fzf >/dev/null 2>&1 || missing="$missing fzf"
    # player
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
    # atomic-ish replace; preserve existing file until moved
    cp "$src" "$tmp" || die "No se pudo copiar $src a $tmp"
    chmod "$mode" "$tmp" || die "No se pudo aplicar permisos a $tmp"
    mv -f "$tmp" "$dest" || die "No se pudo mover $tmp a $dest"
}

main() {
    need_cmd uname
    need_cmd mktemp
    need_cmd chmod
    need_cmd mv
    need_cmd cp
    need_cmd mkdir
    check_platform
    choose_dirs

    case "$BASE_URL" in
        https://*) ;;
        *) die "ANI_CLI_INSTALL_BASE_URL debe usar HTTPS: $BASE_URL" ;;
    esac

    log "Origen de instalación: $BASE_URL"
    log "Destino: bin=$BIN_DIR lib=$LIB_DIR man=$MAN_DIR"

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

    tmpdir="$(mktemp -d "${TMPDIR:-/tmp}/ani-cli-install.XXXXXX")"
    trap 'rm -rf "$tmpdir"' EXIT INT TERM HUP

    core_url="$BASE_URL/$CORE_NAME"
    launcher_url="$BASE_URL/$APP_NAME"
    man_url="$BASE_URL/$MAN_NAME"

    log "Descargando $core_url"
    http_get "$core_url" "$tmpdir/$CORE_NAME"
    log "Descargando $launcher_url"
    http_get "$launcher_url" "$tmpdir/$APP_NAME"
    if [ -n "$MAN_DIR" ]; then
        log "Descargando $man_url"
        http_get "$man_url" "$tmpdir/$MAN_NAME" || { warn "No se pudo descargar la página man; se omite."; MAN_DIR=""; }
    fi

    # Basic validation before install
    [ -s "$tmpdir/$CORE_NAME" ] || die "Descarga vacía: $CORE_NAME"
    [ -s "$tmpdir/$APP_NAME" ] || die "Descarga vacía: $APP_NAME"
    head -n 1 "$tmpdir/$CORE_NAME" | grep -q '^#!/bin/sh' || die "$CORE_NAME no parece un script shell válido."
    head -n 1 "$tmpdir/$APP_NAME" | grep -q '^#!/bin/sh' || die "$APP_NAME no parece un script shell válido."
    grep -q 'version_number=' "$tmpdir/$CORE_NAME" || die "$CORE_NAME no contiene version_number."

    # Bake the source base URL as default update URL when placeholder is present.
    if grep -q '__ANI_CLI_DEFAULT_UPDATE_URL__' "$tmpdir/$CORE_NAME"; then
        sed "s|__ANI_CLI_DEFAULT_UPDATE_URL__|${BASE_URL}/${CORE_NAME}|g" "$tmpdir/$CORE_NAME" > "$tmpdir/${CORE_NAME}.patched"
        mv "$tmpdir/${CORE_NAME}.patched" "$tmpdir/$CORE_NAME"
    fi

    # Optional checksums (user-provided per-file or via checksums file)
    if [ -n "${ANI_CLI_INSTALL_SHA256_URL:-}" ]; then
        case "$ANI_CLI_INSTALL_SHA256_URL" in https://*) ;; *) die "ANI_CLI_INSTALL_SHA256_URL debe usar HTTPS";; esac
        log "Descargando checksums: $ANI_CLI_INSTALL_SHA256_URL"
        http_get "$ANI_CLI_INSTALL_SHA256_URL" "$tmpdir/SHA256SUMS"
        # verify files present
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

    install_file "$tmpdir/$CORE_NAME" "$LIB_DIR/$CORE_NAME" 755
    install_file "$tmpdir/$APP_NAME" "$BIN_DIR/$APP_NAME" 755
    if [ -n "$MAN_DIR" ] && [ -f "$tmpdir/$MAN_NAME" ]; then
        install_file "$tmpdir/$MAN_NAME" "$MAN_DIR/$MAN_NAME" 644
    fi

    check_deps

    log ""
    log "ani-cli instalado correctamente."
    log "Binario: $BIN_DIR/$APP_NAME"
    log "Core:    $LIB_DIR/$CORE_NAME"
    case ":$PATH:" in
        *":$BIN_DIR:"*) ;;
        *) warn "$BIN_DIR no está en PATH. Añádelo, por ejemplo: export PATH=\"$BIN_DIR:\$PATH\"" ;;
    esac
    log "Comprueba con: $APP_NAME --version"
}

main "$@"
