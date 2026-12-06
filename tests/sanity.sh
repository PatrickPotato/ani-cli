#!/bin/sh
set -eu

repo_dir="$(CDPATH= cd -- "$(dirname -- "$0")/.." && pwd)"
cd "$repo_dir"

sh -n ani-cli ani-cli-core tests/sanity.sh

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

printf 'jkanime:one-piece\tOne Piece\nanimeav1:one-piece\tOne Piece\n' >"$tmp_dir/history/ani-hsts"
./ani-cli --delete
[ ! -s "$tmp_dir/history/ani-hsts" ]

sed '/^# MAIN/,$d' ani-cli-core >"$tmp_dir/functions.sh"
(
    . "$tmp_dir/functions.sh"
    search_animeav1_variants() { printf 'av1-slug\tAnimeAV1 title\n'; }
    search_jkanime_variants() { printf 'jk-slug\tJKAnime title\n'; }

    results="$(search_anime example)"
    printf '%s\n' "$results" | grep -q '^animeav1:av1-slug'
    printf '%s\n' "$results" | grep -q '^jkanime:jk-slug'
    ! printf '%s\n' "$results" | grep -Eqi 'anidb|animex|pelisplus|\[(english|spanish)\]'
    menu="$(printf '%s\n' "$results" | build_anime_menu)"
    ! printf '%s\n' "$menu" | grep -Eqi '\[(english|spanish)\]'
    [ "$(site_name_from_ref jkanime:one-piece)" = jkanime ]
    [ "$(site_name_from_ref animeav1:one-piece)" = animeav1 ]
    ! site_name_from_ref anidb:one-piece
    ! site_name_from_ref animex:one-piece
    episodes_list_jkanime() { printf '1\n2\n'; }
    episodes_list_animeav1() { printf '1\n'; }
    [ "$(episodes_list_for_source jkanime jkanime:one-piece 'One Piece')" = "$(printf '1\n2')" ]
    [ "$(episodes_list_for_source animeav1 animeav1:one-piece 'One Piece')" = 1 ]
    ! episodes_list_for_source anidb anidb:one-piece 'One Piece'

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
