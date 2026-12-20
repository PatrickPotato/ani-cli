#!/bin/sh
set -eu

repo_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$repo_dir"

for script in ani-cli ani-cli-core tests/sanity.sh install.sh tests/installer.sh; do
    sh -n "$script"
done

tmp_dir="$(mktemp -d)"
trap 'rm -rf "$tmp_dir"' EXIT HUP INT TERM

export ANI_CLI_HIST_DIR="$tmp_dir/history"
version="$(./ani-cli --version)"
[ "$version" = "3.0.10" ]
mkdir -p "$tmp_dir/history"

help="$(./ani-cli --help)"
printf '%s\n' "$help" | grep -q 'ani-cli \[opciones\]'
printf '%s\n' "$help" | grep -q -- '--continue'
printf '%s\n' "$help" | grep -q -- '--episode'
if printf '%s\n' "$help" | grep -Eqi 'ani-cli-mx|AniDB|AnimeX|PelisPlusHD|SPANISH|ENGLISH'; then
    printf 'Help contains a retired command name, provider, or language selector.\n' >&2
    exit 1
fi

test -x ani-cli
test -x ani-cli-core
test -f ani-cli.cmd
test -f ani-cli.ps1
test -f ani-cli.1
test -f install.sh
test -f install.ps1
test -f tests/installer.sh
test -f tests/install-windows.ps1
test -f docs/instalacion-windows.md

printf 'animeav1:one-piece\tOne Piece\njkanime:one-piece\tOne Piece\n' >"$tmp_dir/history/ani-hsts"
./ani-cli --delete
[ ! -s "$tmp_dir/history/ani-hsts" ]

# install.sh safety surface (no network / no actual install)
grep -q 'ANI_CLI_INSTALL_BASE_URL' install.sh
grep -q -- '--proto' install.sh
grep -q 'https://' install.sh
grep -q 'ANI_CLI_INSTALL_MODE' install.sh
grep -q 'ANI_CLI_INSTALL_OS' install.sh
grep -q 'ANI_CLI_INSTALL_ARCH' install.sh
! grep -q '^[[:space:]]*sudo ' install.sh

# install.ps1 and Windows launcher surface checks
grep -q 'curl.exe' install.ps1
grep -q 'ExecutionPolicy Bypass' install.ps1
grep -q 'Merge-PathEntries' install.ps1
grep -q 'ExecutionPolicy Bypass' ani-cli.cmd
grep -q 'ani-cli.ps1' ani-cli.cmd
grep -q 'ani-cli-launcher.ps1' ani-cli.cmd
grep -q 'ani-cli-launcher.ps1' install.ps1

# HTTPS enforcement
set +e
ANI_CLI_INSTALL_OS=Linux ANI_CLI_INSTALL_ARCH=x86_64 \
    ANI_CLI_INSTALL_BASE_URL="http://127.0.0.1:9" HOME="$tmp_dir/home" \
    sh ./install.sh >"$tmp_dir/install_http.out" 2>&1
rc=$?
set -e
[ "$rc" -ne 0 ]
grep -qi 'https' "$tmp_dir/install_http.out"
[ ! -f "$tmp_dir/home/.local/bin/ani-cli" ]
[ ! -f "$tmp_dir/home/.local/libexec/ani-cli/ani-cli-core" ]

# idempotent local file install (exercises copy/chmod/mv path logic without network)
install_tmp="$tmp_dir/install"
mkdir -p "$install_tmp/src"
cp ani-cli "$install_tmp/src/ani-cli"
cp ani-cli-core "$install_tmp/src/ani-cli-core"
cp ani-cli.1 "$install_tmp/src/ani-cli.1"
cat > "$tmp_dir/install_harness.sh" <<'H'
set -eu
log() { :; }; warn() { :; }; die() { echo "$*" >&2; exit 1; }
mkp() { dir="$1"; [ -d "$dir" ] && return 0; mkdir -p "$dir" 2>/dev/null || return 1; }
install_file() { src="$1"; dest="$2"; mode="$3"; tmp="${dest}.tmp.$$"; cp "$src" "$tmp"; chmod "$mode" "$tmp"; mv -f "$tmp" "$dest"; }
BIN_DIR="$HOME/.local/bin"; LIB_DIR="$HOME/.local/libexec/ani-cli"; MAN_DIR="$HOME/.local/share/man/man1"
mkp "$BIN_DIR"; mkp "$LIB_DIR"; mkp "$MAN_DIR"
install_file "$SRC/ani-cli-core" "$LIB_DIR/ani-cli-core" 755
install_file "$SRC/ani-cli" "$BIN_DIR/ani-cli" 755
install_file "$SRC/ani-cli.1" "$MAN_DIR/ani-cli.1" 644
# idempotent second run
install_file "$SRC/ani-cli-core" "$LIB_DIR/ani-cli-core" 755
install_file "$SRC/ani-cli" "$BIN_DIR/ani-cli" 755
install_file "$SRC/ani-cli.1" "$MAN_DIR/ani-cli.1" 644
test -x "$BIN_DIR/ani-cli"
test -x "$LIB_DIR/ani-cli-core"
test -f "$MAN_DIR/ani-cli.1"
H
HOME="$install_tmp/home" SRC="$install_tmp/src" sh "$tmp_dir/install_harness.sh"
[ -x "$install_tmp/home/.local/bin/ani-cli" ]
[ -x "$install_tmp/home/.local/libexec/ani-cli/ani-cli-core" ]

# Windows launcher surface checks
grep -q 'ANI_CLI_SH' ani-cli.ps1
grep -q 'ANI_CLI_PACKAGE_MANAGER' ani-cli.ps1
grep -q 'shell POSIX' ani-cli.ps1


sed '/^# MAIN/,$d' ani-cli-core >"$tmp_dir/functions.sh"
(
    . "$tmp_dir/functions.sh"
    search_animeav1_variants() { printf 'av1-slug\tAnimeAV1 title\n'; }

    results="$(search_anime example)"
    printf '%s\n' "$results" | grep -q '^animeav1:av1-slug'
    ! printf '%s\n' "$results" | grep -q '^jkanime:'
    ! printf '%s\n' "$results" | grep -Eqi 'anidb|animex|pelisplus|jkanime|\[(english|spanish)\]'
    menu="$(printf '%s\n' "$results" | build_anime_menu)"
    ! printf '%s\n' "$menu" | grep -Eqi '\[(english|spanish)\]'
    [ "$(site_name_from_ref animeav1:one-piece)" = animeav1 ]
    ! site_name_from_ref jkanime:one-piece
    ! site_name_from_ref anidb:one-piece
    episodes_list_animeav1() { printf '1\n2\n'; }
    [ "$(episodes_list_for_source animeav1 animeav1:one-piece 'One Piece')" = "$(printf '1\n2')" ]
    ! episodes_list_for_source jkanime jkanime:one-piece 'One Piece'

    links='1080 >https://video.test/1080.m3u8
720 >https://video.test/720.m3u8
480 >https://video.test/480.m3u8
resolution >https://video.test/1080.m3u8>1080
resolution >https://video.test/720.m3u8>720
resolution >https://video.test/480.m3u8>480
source >https://video.test/1080.m3u8>AnimeAV1
site >https://video.test/1080.m3u8>AnimeAV1
language >https://video.test/1080.m3u8>sub
source >https://video.test/720.m3u8>AnimeAV1
site >https://video.test/720.m3u8>AnimeAV1
language >https://video.test/720.m3u8>sub
source >https://video.test/480.m3u8>AnimeAV1
site >https://video.test/480.m3u8>AnimeAV1
language >https://video.test/480.m3u8>sub'
    player_function=debug
    quality=best
    select_quality "$quality"
    [ "$episode" = 'https://video.test/1080.m3u8' ]
    quality=720
    select_quality "$quality"
    [ "$episode" = 'https://video.test/720.m3u8' ]
)

printf 'Las comprobaciones de sintaxis, interfaz, proveedores y selector pasaron.\n'
