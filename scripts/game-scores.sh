#!/usr/bin/env bash
set -Eeuo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
build="${PLAINROOT_GAMES_BUILD_ROOT:-$root/build}/plainroot-game-scores"
api="${PLAINROOT_GAMES_API_ROOT:-$root/../plainroot-api}"
api_build="${PLAINROOT_GAMES_API_BUILD_ROOT:-$api/build}"
scripts="${PLAINROOT_SCRIPTS_ROOT:-$root/../plainroot-scripts}"
stage="${PLAINROOT_GAMES_STAGE_ROOT:-$root/.stage}"
prefix="${PLAINROOT_PREFIX:-/usr}"
for variable in build api_build scripts stage; do
    if [[ "${!variable}" != /* ]]; then
        printf -v "$variable" '%s/%s' "$root" "${!variable}"
    fi
done

case "${1:-}" in
    build|test|stage) [[ "$#" == 1 ]] ;;
    *) false ;;
esac || {
    printf 'Usage: %s {build|test|stage}\n' "${0##*/}" >&2
    exit 2
}
if [[ "$prefix" != /* || "$stage" == / ]]; then
    printf 'error: invalid score library stage directory or install prefix\n' >&2
    exit 2
fi

source "$scripts/lib/meson.sh"
core_build="$api_build/plainroot-core"
if [[ -d "$core_build/meson-uninstalled" ]]; then
    export PKG_CONFIG_PATH="$core_build/meson-uninstalled${PKG_CONFIG_PATH:+:$PKG_CONFIG_PATH}"
    export LD_LIBRARY_PATH="$core_build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
fi
configure_key="$(printf '%s\n' "$prefix" "${PKG_CONFIG_PATH:-}" | sha256sum | cut -d' ' -f1)"
if ! plainroot_meson_ninja_tree_ready "$build" ||
    [[ "$(cat "$build/.plainroot-configure" 2>/dev/null || true)" != "$configure_key" ]]; then
    plainroot_meson_configure "$root/plainroot-game-scores" "$build" \
        --prefix "$prefix" -Dpkg_config_path="${PKG_CONFIG_PATH:-}"
    printf '%s\n' "$configure_key" > "$build/.plainroot-configure"
fi
meson compile -C "$build"
case "$1" in
    test) "$scripts/bin/meson-tests" "$build" ;;
    stage) meson install -C "$build" --no-rebuild --destdir "$stage" ;;
esac
