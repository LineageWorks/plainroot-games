#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd -- "$script_dir/.." && pwd)"
source "$script_dir/shared-scripts.sh"
locale_runner="$(plainroot_shared_script "$project_root" bin/run-localized)"
api_root="${PLAINROOT_GAMES_API_ROOT:-$project_root/../plainroot-api}"
api_build_root="${PLAINROOT_GAMES_API_BUILD_ROOT:-$api_root/build}"
build_root="${PLAINROOT_GAMES_BUILD_ROOT:-$project_root/build}"
[[ "$api_root" == /* ]] || api_root="$project_root/$api_root"
[[ "$api_build_root" == /* ]] || api_build_root="$project_root/$api_build_root"
[[ "$build_root" == /* ]] || build_root="$project_root/$build_root"

"$script_dir/workspace.sh" build-if-needed

library_path=""
for directory in "$api_build_root"/plainroot-* "$build_root"/plainroot-*; do
  [[ -f "$directory/meson-private/coredata.dat" ]] || continue
  if [[ -n "$library_path" ]]; then
    library_path+=:
  fi
  library_path+="$directory"
done
if [[ -n "${LD_LIBRARY_PATH:-}" ]]; then
  library_path+="${library_path:+:}${LD_LIBRARY_PATH}"
fi
export LD_LIBRARY_PATH="$library_path"
exec "$locale_runner" \
  "${PLAINROOT_LOCALE:-system}" "$build_root/plainroot-snake/po" \
  "$build_root/plainroot-snake/plainroot-snake" "$@"
