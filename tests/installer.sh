#!/bin/sh
# Offline tests for install.sh. Fake curl/uname keep this away from the network
# and from the real HOME/PATH of the machine running the tests.
set -eu

repo_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
tmp_dir="$(mktemp -d "${TMPDIR:-/tmp}/ani-cli-installer-test.XXXXXX")"
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

fail() {
    printf 'FAIL: %s\n' "$*" >&2
    exit 1
}

count_matches() {
    grep -F -c "$1" "$2" 2>/dev/null || true
}

assert_file() {
    [ -f "$1" ] || fail "Falta el archivo: $1"
}

assert_exec() {
    [ -x "$1" ] || fail "Falta el permiso de ejecución: $1"
}

assert_no_file() {
    [ ! -f "$1" ] || fail "No debería existir: $1"
}

mkdir -p "$tmp_dir/bin" "$tmp_dir/tmp"

cat >"$tmp_dir/bin/uname" <<'EOF'
#!/bin/sh
case "${1:-}" in
    -s) printf '%s\n' "${FAKE_UNAME_S:-Linux}" ;;
    -m) printf '%s\n' "${FAKE_UNAME_M:-x86_64}" ;;
    *) printf '%s\n' "${FAKE_UNAME_S:-Linux}" ;;
esac
EOF
chmod +x "$tmp_dir/bin/uname"

cat >"$tmp_dir/bin/curl" <<'EOF'
#!/bin/sh
out=""
url=""
while [ "$#" -gt 0 ]; do
    case "$1" in
        -o|--output) out="$2"; shift 2 ;;
        --proto|--proto-redir|--connect-timeout|--max-time) shift 2 ;;
        -*) shift ;;
        *) url="$1"; shift ;;
    esac
done
[ -n "$out" ] || exit 2
case "$url" in
    *"/fail/"*) exit 22 ;;
    *"/ani-cli-core") cp "$FAKE_SRC/ani-cli-core" "$out" ;;
    *"/ani-cli.1") cp "$FAKE_SRC/ani-cli.1" "$out" ;;
    *"/ani-cli") cp "$FAKE_SRC/ani-cli" "$out" ;;
    *) exit 22 ;;
esac
EOF
chmod +x "$tmp_dir/bin/curl"

run_install() {
    os="$1"
    arch="$2"
    base_url="$3"
    home_dir="$4"
    bin_dir="$5"
    lib_dir="$6"
    man_dir="$7"
    profile="$8"
    log="$9"

    mkdir -p "$home_dir" "$tmp_dir/tmp"
    HOME="$home_dir" \
    TMPDIR="$tmp_dir/tmp" \
    PATH="$tmp_dir/bin:$PATH" \
    SHELL="/bin/sh" \
    ANI_CLI_INSTALL_MODE=user \
    ANI_CLI_INSTALL_DIR="$bin_dir" \
    ANI_CLI_INSTALL_LIB_DIR="$lib_dir" \
    ANI_CLI_INSTALL_MAN_DIR="$man_dir" \
    ANI_CLI_INSTALL_PROFILE="$profile" \
    ANI_CLI_INSTALL_BASE_URL="$base_url" \
    ANI_CLI_INSTALL_SKIP_DEPS=1 \
    FAKE_SRC="$repo_dir" \
    FAKE_UNAME_S="$os" \
    FAKE_UNAME_M="$arch" \
    sh "$repo_dir/install.sh" >"$log" 2>&1
}

# Linux/x86_64: install, detect, bake update URL and add PATH once.
linux_home="$tmp_dir/home-linux"
linux_bin="$linux_home/bin"
linux_lib="$linux_home/lib"
linux_man="$linux_home/man"
linux_profile="$linux_home/.profile"
linux_log="$tmp_dir/linux.log"
run_install Linux x86_64 "https://example.invalid/ani-cli" "$linux_home" "$linux_bin" "$linux_lib" "$linux_man" "$linux_profile" "$linux_log" ||
    fail "La instalación Linux/x86_64 falló"
grep -q 'Plataforma detectada: linux/x86_64' "$linux_log" || fail "No se detectó Linux/x86_64"
assert_exec "$linux_bin/ani-cli"
assert_exec "$linux_lib/ani-cli-core"
assert_file "$linux_man/ani-cli.1"
grep -q 'https://example.invalid/ani-cli/ani-cli-core' "$linux_lib/ani-cli-core" ||
    fail "No se guardó la URL oficial de actualización"
[ "$(count_matches '# >>> ani-cli installer >>>' "$linux_profile")" -eq 1 ] ||
    fail "Falta el bloque de PATH"
[ "$(count_matches '# <<< ani-cli installer <<<' "$linux_profile")" -eq 1 ] ||
    fail "Falta el cierre del bloque de PATH"
[ "$(count_matches "export PATH=\"$linux_bin:\$PATH\"" "$linux_profile")" -eq 1 ] ||
    fail "La entrada de PATH no se añadió exactamente una vez"

# Reinstall: same paths, no duplicate PATH entries, files still present.
run_install Linux x86_64 "https://example.invalid/ani-cli" "$linux_home" "$linux_bin" "$linux_lib" "$linux_man" "$linux_profile" "$linux_log" ||
    fail "La reinstalación Linux falló"
assert_exec "$linux_bin/ani-cli"
assert_exec "$linux_lib/ani-cli-core"
[ "$(count_matches "export PATH=\"$linux_bin:\$PATH\"" "$linux_profile")" -eq 1 ] ||
    fail "La reinstalación duplicó la entrada de PATH"

# macOS/arm64 detection and install.
mac_home="$tmp_dir/home-mac"
mac_bin="$mac_home/bin"
mac_lib="$mac_home/lib"
mac_man="$mac_home/man"
mac_profile="$mac_home/.zshrc"
mac_log="$tmp_dir/mac.log"
run_install Darwin arm64 "https://example.invalid/ani-cli" "$mac_home" "$mac_bin" "$mac_lib" "$mac_man" "$mac_profile" "$mac_log" ||
    fail "La instalación macOS/arm64 falló"
grep -q 'Plataforma detectada: macos/arm64' "$mac_log" || fail "No se detectó macOS/arm64"
assert_exec "$mac_bin/ani-cli"
assert_exec "$mac_lib/ani-cli-core"

# Failed download: non-zero exit, no installed files, temp files cleaned.
fail_home="$tmp_dir/home-fail"
fail_bin="$fail_home/bin"
fail_lib="$fail_home/lib"
fail_man="$fail_home/man"
fail_log="$tmp_dir/fail.log"
if run_install Linux x86_64 "https://example.invalid/fail/ani-cli" "$fail_home" "$fail_bin" "$fail_lib" "$fail_man" "$fail_home/.profile" "$fail_log"; then
    fail "La descarga fallida terminó con éxito"
fi
grep -q 'No se pudo descargar' "$fail_log" || fail "No se informó del fallo de descarga"
assert_no_file "$fail_bin/ani-cli"
assert_no_file "$fail_lib/ani-cli-core"
[ -z "$(find "$tmp_dir/tmp" -name 'ani-cli-install.*' -print)" ] ||
    fail "Quedaron archivos temporales tras el fallo"

# HTTP is rejected before any download/install.
http_home="$tmp_dir/home-http"
http_log="$tmp_dir/http.log"
if run_install Linux x86_64 "http://example.invalid/ani-cli" "$http_home" "$http_home/bin" "$http_home/lib" "$http_home/man" "$http_home/.profile" "$http_log"; then
    fail "Se aceptó una URL HTTP"
fi
grep -qi 'HTTPS' "$http_log" || fail "No se explicó que se requiere HTTPS"
assert_no_file "$http_home/bin/ani-cli"

# Windows through the POSIX installer must direct the user to install.ps1.
win_home="$tmp_dir/home-win"
win_log="$tmp_dir/win.log"
if run_install MINGW64_NT-10.0 x86_64 "https://example.invalid/ani-cli" "$win_home" "$win_home/bin" "$win_home/lib" "$win_home/man" "$win_home/.profile" "$win_log"; then
    fail "install.sh aceptó Windows"
fi
grep -q 'install.ps1' "$win_log" || fail "install.sh no indicó install.ps1 para Windows"

# Unknown OS is rejected clearly.
other_home="$tmp_dir/home-other"
other_log="$tmp_dir/other.log"
if run_install FreeBSD x86_64 "https://example.invalid/ani-cli" "$other_home" "$other_home/bin" "$other_home/lib" "$other_home/man" "$other_home/.profile" "$other_log"; then
    fail "Se aceptó un sistema no compatible"
fi
grep -q 'no compatible' "$other_log" || fail "No se informó del sistema no compatible"

printf 'Pruebas de install.sh: OK\n'
