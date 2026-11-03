#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd -- "$script_dir/.." && pwd)"
desktop_root="${PLAINROOT_GAMES_DESKTOP_ROOT:-$project_root/../plainroot-desktop}"
build_root="${PLAINROOT_GAMES_BUILD_ROOT:-$project_root/build}"

if [[ ! -f "$desktop_root/plainroot-wayland/meson.build" ]]; then
  echo "plainroot-games: desktop workspace not found at $desktop_root" >&2
  exit 1
fi

pkg_config_path=""
for directory in "$desktop_root"/build/plainroot-*/meson-uninstalled; do
  [[ -d "$directory" ]] || continue
  if [[ -n "$pkg_config_path" ]]; then
    pkg_config_path+=:
  fi
  pkg_config_path+="$directory"
done
if [[ -n "${PKG_CONFIG_PATH:-}" ]]; then
  pkg_config_path+="${pkg_config_path:+:}${PKG_CONFIG_PATH}"
fi
export PKG_CONFIG_PATH="$pkg_config_path"

if [[ -f "$build_root/meson-private/coredata.dat" ]]; then
  meson setup --reconfigure "$build_root" "$project_root"
else
  meson setup "$build_root" "$project_root"
fi
meson compile -C "$build_root"
