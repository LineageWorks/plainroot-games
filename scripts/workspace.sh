#!/usr/bin/env bash
set -Eeuo pipefail

ROOT_DIR="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
DESKTOP_ROOT="${PLAINROOT_GAMES_DESKTOP_ROOT:-$ROOT_DIR/../plainroot-desktop}"
BUILD_ROOT="${PLAINROOT_GAMES_BUILD_ROOT:-$ROOT_DIR/build}"
STAGE_ROOT="${PLAINROOT_GAMES_STAGE_ROOT:-$ROOT_DIR/.stage}"
PREFIX="${PLAINROOT_PREFIX:-/usr}"
BUILD_TYPE="${PLAINROOT_BUILD_TYPE:-debugoptimized}"
JOBS="${PLAINROOT_BUILD_JOBS:-$(getconf _NPROCESSORS_ONLN 2>/dev/null || printf '2')}"
PROJECTS=(plainroot-game-engine plainroot-snake)

usage() {
  printf 'Usage: %s {build|build-if-needed|stage}\n' "${0##*/}"
}

if (($# != 1)); then
  usage >&2
  exit 2
fi
ACTION="$1"
case "$ACTION" in
  build|build-if-needed|stage) ;;
  *) usage >&2; exit 2 ;;
esac

if [[ ! "$JOBS" =~ ^[1-9][0-9]*$ ]]; then
  printf 'error: PLAINROOT_BUILD_JOBS must be a positive integer\n' >&2
  exit 2
fi
if [[ "${PLAINROOT_REBUILD:-1}" != 0 && "${PLAINROOT_REBUILD:-1}" != 1 ]]; then
  printf 'error: PLAINROOT_REBUILD must be 0 or 1\n' >&2
  exit 2
fi

for variable in BUILD_ROOT STAGE_ROOT; do
  if [[ "${!variable}" != /* ]]; then
    printf -v "$variable" '%s/%s' "$ROOT_DIR" "${!variable}"
  fi
  if [[ "${!variable}" == / || -z "${!variable}" ]]; then
    printf 'error: refusing unsafe build/stage path: %s\n' "${!variable}" >&2
    exit 2
  fi
done

if [[ ! -f "$DESKTOP_ROOT/plainroot-wayland/meson.build" ]]; then
  printf 'error: plainroot-desktop workspace not found: %s\n' "$DESKTOP_ROOT" >&2
  exit 1
fi

LOCAL_PKGCONFIG_PATH=""
for directory in "$DESKTOP_ROOT"/build/plainroot-*/meson-uninstalled; do
  [[ -d "$directory" ]] || continue
  LOCAL_PKGCONFIG_PATH+="${LOCAL_PKGCONFIG_PATH:+:}$directory"
done
for project in "${PROJECTS[@]}"; do
  LOCAL_PKGCONFIG_PATH+="${LOCAL_PKGCONFIG_PATH:+:}$BUILD_ROOT/$project/meson-uninstalled"
done
if [[ -z "$LOCAL_PKGCONFIG_PATH" ]]; then
  printf 'error: desktop libraries are not built; run just build in plainroot-desktop first\n' >&2
  exit 1
fi
export PKG_CONFIG_PATH="$LOCAL_PKGCONFIG_PATH"

MESON_ARGS=(
  --prefix "$PREFIX"
  --buildtype "$BUILD_TYPE"
  --pkg-config-path "$LOCAL_PKGCONFIG_PATH"
)

configure_and_build() {
  local project="$1"
  local project_dir="$ROOT_DIR/$project"
  local build_dir="$BUILD_ROOT/$project"
  local dependency workspace_dependency pc_file dependency_info expected_build_dir
  local -a dependencies=()

  if [[ ! -f "$project_dir/meson.build" ]]; then
    printf 'error: missing Meson project: %s\n' "$project_dir" >&2
    exit 1
  fi

  mapfile -t dependencies < <(
    sed -nE "s/^[[:space:]]*[[:alnum:]_]+[[:space:]]*=[[:space:]]*dependency\(['\"](plainroot-[[:alnum:]-]+)['\"].*/\1/p" \
      "$project_dir/meson.build" | sort -u
  )
  for dependency in "${dependencies[@]}"; do
    workspace_dependency="$DESKTOP_ROOT/build/$dependency/meson-uninstalled/$dependency-uninstalled.pc"
    if [[ "$dependency" == plainroot-game-engine ]]; then
      workspace_dependency="$BUILD_ROOT/$dependency/meson-uninstalled/$dependency-uninstalled.pc"
    fi
    if [[ ! -f "$workspace_dependency" ]]; then
      printf 'error: %s requires %s from the workspace build, but its package is missing: %s\n' \
        "$project" "$dependency" "$workspace_dependency" >&2
      exit 1
    fi
  done

  printf '\n==> Configure and build %s\n' "$project"
  if [[ -f "$build_dir/meson-private/coredata.dat" && -f "$build_dir/build.ninja" ]]; then
    meson configure "$build_dir" --clearcache "${MESON_ARGS[@]}"
  elif [[ -f "$build_dir/meson-private/coredata.dat" ]]; then
    meson setup --reconfigure "$build_dir" "$project_dir" "${MESON_ARGS[@]}"
  else
    meson setup "$build_dir" "$project_dir" "${MESON_ARGS[@]}"
  fi
  meson compile -C "$build_dir" -j "$JOBS"

  if ((${#dependencies[@]})); then
    dependency_info="$(meson introspect --dependencies "$build_dir")"
    for dependency in "${dependencies[@]}"; do
      if [[ "$dependency" == plainroot-game-engine ]]; then
        workspace_dependency="$BUILD_ROOT/$dependency"
      else
        workspace_dependency="$DESKTOP_ROOT/build/$dependency"
      fi
      expected_build_dir="$(cd -- "$workspace_dependency" && pwd -P)"
      if ! grep -Fq "$expected_build_dir/" <<<"$dependency_info"; then
        printf 'error: %s did not resolve %s from workspace build %s\n' \
          "$project" "$dependency" "$expected_build_dir" >&2
        exit 1
      fi
    done
  fi
}

build_all() {
  printf 'Workspace: %s\nBuild tree: %s\nPrefix: %s\n' \
    "$ROOT_DIR" "$BUILD_ROOT" "$PREFIX"
  printf 'Parallel jobs: %s\n' "$JOBS"
  for project in "${PROJECTS[@]}"; do
    configure_and_build "$project"
  done
}

build_tree_exists() {
  local project
  for project in "${PROJECTS[@]}"; do
    if [[ ! -f "$BUILD_ROOT/$project/meson-private/coredata.dat" || \
          ! -f "$BUILD_ROOT/$project/build.ninja" ]]; then
      printf '==> Build tree is incomplete: %s needs Meson setup\n' "$project"
      return 1
    fi
  done
}

stage_outputs() {
  local project
  for project in "${PROJECTS[@]}"; do
    printf '\n==> Stage %s under %s\n' "$project" "$STAGE_ROOT"
    meson install -C "$BUILD_ROOT/$project" --no-rebuild --destdir "$STAGE_ROOT"
  done
}

case "$ACTION" in
  build) build_all ;;
  build-if-needed)
    if [[ "${PLAINROOT_REBUILD:-1}" == 1 ]] || ! build_tree_exists; then
      build_all
    else
      printf '==> Reusing existing workspace build (PLAINROOT_REBUILD=0)\n'
    fi
    ;;
  stage)
    if [[ "${PLAINROOT_REBUILD:-1}" == 1 ]] || ! build_tree_exists; then
      build_all
    else
      printf '==> Reusing existing workspace build (PLAINROOT_REBUILD=0)\n'
    fi
    stage_outputs
    ;;
esac
