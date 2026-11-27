#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd)"
project_root="$(cd -- "$script_dir/.." && pwd)"
source "$script_dir/shared-scripts.sh"
locale_runner="$(plainroot_shared_script "$project_root" bin/run-localized)"
desktop_root="${PLAINROOT_GAMES_DESKTOP_ROOT:-$project_root/../plainroot-desktop}"
build_root="${PLAINROOT_GAMES_BUILD_ROOT:-$project_root/build}"
[[ "$desktop_root" == /* ]] || desktop_root="$project_root/$desktop_root"
[[ "$build_root" == /* ]] || build_root="$project_root/$build_root"

"$script_dir/workspace.sh" build-if-needed

library_path=""
for directory in "$desktop_root"/build/plainroot-*; do
  [[ -d "$directory" ]] || continue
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
