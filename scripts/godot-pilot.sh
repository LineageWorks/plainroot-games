#!/usr/bin/env bash
set -Eeuo pipefail

root="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")/.." && pwd -P)"
project="$root/plainroot-snake/godot"
bridge="$root/plainroot-godot"
build="${PLAINROOT_GAMES_BUILD_ROOT:-$root/build}"
api="${PLAINROOT_GAMES_API_ROOT:-$root/../plainroot-api}"
api_build="${PLAINROOT_GAMES_API_BUILD_ROOT:-$api/build}"
jobs="${PLAINROOT_BUILD_JOBS:-$(getconf _NPROCESSORS_ONLN)}"
for variable in build api_build; do
    if [[ "${!variable}" != /* ]]; then
        printf -v "$variable" '%s/%s' "$root" "${!variable}"
    fi
done
scores_build="$build/plainroot-game-scores"

release=4.8-stable
template_version="${release/-/.}"
editor_version="$template_version.official.6b1d9928d"
editor_name="Godot_v${release}_linux.x86_64"
templates_sha=b8469c093e25fab3b78c8e3e12474cd962550116ba363eac7bb83adc9c730c78
editor_sha=df6cc1aa1dab73ae61bfe9607a4cbcd8e9d8312f1c2792bc7234c2c3bb3b8893
templates_archive="Godot_v${release}_export_templates.tpz"
bindings_revision=327ba4aadfd28837d46d7524e8e69283b9af0c62
toolchain="$build/godot-toolchain"
bindings="$toolchain/godot-cpp"
editor="${PLAINROOT_GODOT:-$toolchain/$editor_name}"
snake_locales=(de ru ar he it)
runtime_libraries=(libplainroot-config.so.1 libplainroot-core.so.0 libplainroot-game-scores.so.0 libplainroot-i18n.so.0
    libplainroot-render.so.0 libplainroot-settings-client.so.0 libplainroot-ui.so.0)

usage() {
    printf 'Usage: %s {build|build-if-needed|test|stage|run [--fullscreen] [GAME_ARGUMENTS...]|build-blocks|test-blocks|stage-blocks|run-blocks [GODOT_ARGUMENTS...]|build-breaker|test-breaker|stage-breaker|run-breaker [GODOT_ARGUMENTS...]|build-relay|test-relay|stage-relay|run-relay [GODOT_ARGUMENTS...]|build-dascapital|test-dascapital|stage-dascapital|run-dascapital [GODOT_ARGUMENTS...]|demo [GODOT_ARGUMENTS...]|stage-demo|check-wayland [report|strict]}\n' "${0##*/}"
}

download_release() {
    local file="$1" checksum="$2" url="https://github.com/godotengine/godot-builds/releases/download"
    if [[ ! -f "$toolchain/$file" ]]; then
        curl --fail --location --retry 2 --silent --show-error \
            --output "$toolchain/$file.part" "$url/$release/$file"
        mv -- "$toolchain/$file.part" "$toolchain/$file"
    fi
    printf '%s  %s\n' "$checksum" "$toolchain/$file" | sha256sum --check --status || {
        printf 'error: checksum mismatch for %s\n' "$toolchain/$file" >&2
        return 1
    }
}

game_locale_args() {
    engine_args=()
    case "${PLAINROOT_LOCALE:-system}" in
        system) ;;
        en|de|ru|ar|he|it) engine_args+=(--language "$PLAINROOT_LOCALE") ;;
        *) printf 'error: unsupported game locale: %s\n' "$PLAINROOT_LOCALE" >&2; return 2 ;;
    esac
}

prepare_editor() {
    mkdir -p -- "$toolchain"
    if [[ ! -x "$editor" && -z "${PLAINROOT_GODOT:-}" ]]; then
        download_release "$editor_name.zip" "$editor_sha"
        unzip -qo "$toolchain/$editor_name.zip" "$editor_name" -d "$toolchain"
    fi
    if [[ ! -x "$editor" ]]; then
        printf 'error: no Godot editor executable at %s\n' "$editor" >&2
        return 1
    fi
}

prepare() {
    if [[ ! "$jobs" =~ ^[1-9][0-9]*$ ]]; then
        printf 'error: PLAINROOT_BUILD_JOBS must be a positive integer\n' >&2
        return 2
    fi
    prepare_editor
    if [[ ! -d "$bindings/.git" ]]; then
        git init -q "$bindings"
    fi
    if [[ "$(git -C "$bindings" rev-parse --verify HEAD 2>/dev/null || true)" != "$bindings_revision" ]]; then
        git -C "$bindings" fetch -q --depth 1 https://github.com/godotengine/godot-cpp.git "$bindings_revision"
        git -C "$bindings" switch --quiet --detach "$bindings_revision"
    fi

    local pc_dirs="" lib_dirs="" directory
    for directory in "$api_build"/plainroot-*; do
        [[ -d "$directory/meson-uninstalled" ]] || continue
        pc_dirs+="${pc_dirs:+:}$directory/meson-uninstalled"
        lib_dirs+="${lib_dirs:+:}$directory"
    done
    if [[ -z "$pc_dirs" ]]; then
        printf 'error: Plainroot API build packages are missing under %s\n' "$api_build" >&2
        return 1
    fi
    "$root/scripts/game-scores.sh" build
    export PKG_CONFIG_PATH="$scores_build/meson-uninstalled:$pc_dirs"
    export LD_LIBRARY_PATH="$scores_build:$lib_dirs${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
}

build_project() {
    local native="$build/snake-godot-native"
    local configure_key
    configure_key="$(printf '%s\n' "$project" "$bridge" "$bindings" "$bindings_revision" "$PKG_CONFIG_PATH" |
        sha256sum | cut -d' ' -f1)"
    if [[ ! -f "$native/build.ninja" || "$(cat "$native/.plainroot-configure" 2>/dev/null || true)" != "$configure_key" ]]; then
        cmake -S "$project/native" -B "$native" -G Ninja \
            -D CMAKE_BUILD_TYPE=Release -D GODOT_CPP_DIR="$bindings" \
            -D PLAINROOT_GODOT_DIR="$bridge"
        printf '%s\n' "$configure_key" > "$native/.plainroot-configure"
    fi
    cmake --build "$build/snake-godot-native" --parallel "$jobs"
    mkdir -p -- "$project/locale"
    local locale
    for locale in "${snake_locales[@]}"; do
        cp -- "$project/../po/$locale.po" "$project/locale/"
    done
    cmake --install "$build/snake-godot-native" --prefix "$project"
    refresh_export_libraries "$project"
    import_project "$project"
    touch -- "$native/.plainroot-imported"
}

snake_build_exists() {
    local locale library
    [[ -f "$build/snake-godot-native/.plainroot-imported" &&
        -f "$build/snake-godot-native/build.ninja" &&
        -f "$project/.godot/extension_list.cfg" && -f "$project/assets/atlas.json" &&
        -f "$project/assets/dark/atlas.png.import" && -f "$project/assets/light/atlas.png.import" &&
        -f "$project/plainroot.gdextension" && -f "$project/pause_overlay.gd" &&
        -f "$project/plainroot_score_rows.gd" ]] || return 1
    for library in libplainroot_snake_godot.so libplainroot_godot.so "${runtime_libraries[@]}"; do
        [[ -f "$project/bin/$library" ]] || return 1
    done
    for locale in "${snake_locales[@]}"; do
        [[ -f "$project/locale/$locale.po" ]] || return 1
    done
}

prepare_snake() {
    case "${PLAINROOT_REBUILD:-1}" in
        0)
            if snake_build_exists; then
                printf '==> Reusing existing Godot Snake build (PLAINROOT_REBUILD=0)\n'
                refresh_export_libraries "$project"
                return
            fi
            ;;
        1) ;;
        *) printf 'error: PLAINROOT_REBUILD must be 0 or 1\n' >&2; return 2 ;;
    esac
    build_project
}

test_project() (
    local test_data
    test_data="$(mktemp -d)"
    trap 'rm -rf -- "$test_data"' EXIT
    export XDG_CONFIG_HOME="$test_data/config" XDG_DATA_HOME="$test_data/data"
    export XDG_CACHE_HOME="$test_data/cache"
    mkdir -p -- "$XDG_CONFIG_HOME" "$XDG_DATA_HOME" "$XDG_CACHE_HOME"
    unset PLAINROOT_GODOT_PROBE_FONT
    ulimit -c 0
    timeout --kill-after=3s 30s "$editor" --headless --language "$2" --path "$1" --script "$3"
)

build_editor() (
    local data="$build/godot-export-data"
    ulimit -c 0
    export XDG_CONFIG_HOME="$data/config" XDG_DATA_HOME="$data" XDG_CACHE_HOME="$data/cache"
    mkdir -p -- "$XDG_CONFIG_HOME" "$XDG_CACHE_HOME"
    exec "$editor" "$@"
)

import_project() (
    local target="$1" extensions="$1/.godot/extension_list.cfg" descriptor resource
    # Register native extensions before Godot imports the project.
    shopt -s nullglob
    mkdir -p -- "$target/.godot"
    touch -- "$extensions"
    for descriptor in "$target"/*.gdextension; do
        resource="res://${descriptor##*/}"
        if ! grep -Fxq -- "$resource" "$extensions"; then
            printf '%s\n' "$resource" >> "$extensions"
        fi
    done
    build_editor --headless --path "$target" --editor --import
)

refresh_export_libraries() {
    local target="$1" stage="$build/godot-api-stage" dep name file
    for dep in plainroot-config plainroot-core plainroot-i18n plainroot-render plainroot-settings-client plainroot-ui; do
        meson install -C "$api_build/$dep" --no-rebuild --destdir "$stage" --quiet
    done
    meson install -C "$scores_build" --no-rebuild --destdir "$stage" --quiet
    for name in "${runtime_libraries[@]}"; do
        file="$(find "$stage" -name "$name" -print -quit)"
        if [[ ! -f "$file" ]]; then
            printf 'error: missing staged API library %s\n' "$name" >&2
            return 1
        fi
        install -m 0644 -- "$file" "$target/bin/$name"
    done
}

install_export_notices() {
    local game_source="$1" name="$2" destination="$3"
    local godot_notices="$root/third-party/godot"
    local library component source index
    local -a files=("$game_source/LICENSE" "$bridge/LICENSE" "$bindings/LICENSE.md")
    local -a paths=(LICENSE plainroot-godot/LICENSE godot-cpp/LICENSE.md)

    if [[ "$(cat "$godot_notices/VERSION")" != "$editor_version" ]]; then
        printf 'error: Godot notices must match the pinned version %s\n' "$editor_version" >&2
        return 1
    fi
    for source in LICENSE.txt COPYRIGHT.txt AUTHORS.md VERSION; do
        files+=("$godot_notices/$source")
        paths+=("godot/$source")
    done
    for library in "${runtime_libraries[@]}"; do
        component="${library#lib}"
        component="${component%%.so.*}"
        source="$api/$component/LICENSE"
        if [[ "$component" == plainroot-game-scores ]]; then
            source="$root/$component/LICENSE"
        fi
        files+=("$source")
        paths+=("$component/LICENSE")
    done
    if [[ "$name" == plainroot-dascapital ]]; then
        files+=("$root/CapitalismGameCore/LICENSE")
        paths+=(CapitalismGameCore/LICENSE)
    fi
    for source in "${files[@]}"; do
        if [[ ! -f "$source" || ! -r "$source" ]]; then
            printf 'error: missing license notice %s\n' "$source" >&2
            return 1
        fi
    done
    for index in "${!files[@]}"; do
        install -Dm644 -- "${files[index]}" "$destination/${paths[index]}"
    done
}

stage_project() {
    local target="$1" name="$2" launcher_alias="${3:-}"
    local stage="${PLAINROOT_GAMES_STAGE_ROOT:-$root/.stage}"
    local prefix="${PLAINROOT_PREFIX:-/usr}"
    local templates="$toolchain/$release/templates"
    local output data
    [[ "$stage" == /* ]] || stage="$root/$stage"
    if [[ "$stage" == / || "$prefix" != /* ]]; then
        printf 'error: invalid Godot stage directory or install prefix\n' >&2
        return 2
    fi
    if [[ "$("$editor" --version)" != "$editor_version" ]]; then
        printf 'error: Linux export requires Godot %s\n' "$editor_version" >&2
        return 1
    fi
    if [[ ! -x "$templates/linux_release.x86_64" || ! -f "$templates/version.txt" ]]; then
        download_release "$templates_archive" "$templates_sha"
        unzip -qo "$toolchain/$templates_archive" templates/linux_release.x86_64 templates/version.txt -d "$toolchain/$release"
    fi
    if [[ "$(cat "$templates/version.txt")" != "$template_version" ]]; then
        printf 'error: unexpected Godot template version\n' >&2
        return 1
    fi
    install_export_notices "${target%/*}" "$name" "$stage$prefix/share/licenses/$name"
    data="$build/godot-export-data"
    output="$stage$prefix/lib/plainroot/games/$name"
    mkdir -p -- "$output" "$stage$prefix/bin" "$data/godot/export_templates"
    ln -sfnT -- "$templates" "$data/godot/export_templates/$template_version"
    build_editor --headless --path "$target" \
        --export-release "Linux" "$output/$name"
    [[ -x "$output/$name" && -f "$output/$name.pck" ]]
    ln -sfnT -- "../lib/plainroot/games/$name/$name" "$stage$prefix/bin/$name"
    if [[ -n "$launcher_alias" ]]; then
        ln -sfnT -- "$name" "$stage$prefix/bin/$launcher_alias"
    fi
    if [[ "$name" == plainroot-snake ]]; then
        install -Dm644 -- "$root/plainroot-snake/theme-generator/generator.json" \
            "$stage$prefix/share/plainroot/appearance/generators/org.plainroot.snake/generator.json"
    fi
    if [[ "$name" == plainroot-dascapital ]]; then
        local game_dir="${target%/godot}" size
        install -Dm644 -- "$game_dir/packaging/linux/$name.desktop" "$stage$prefix/share/applications/$name.desktop"
        for size in 32 64 128 256; do
            install -Dm644 -- "$target/assets/identity/launcher_dark_${size}.png" \
                "$stage$prefix/share/icons/hicolor/${size}x${size}/apps/$name.png"
        done
        install -Dm644 -- "$game_dir/ARTWORK.md" "$stage$prefix/share/doc/$name/ARTWORK.md"
        install -Dm644 -- "$game_dir/LICENSE.artwork" "$stage$prefix/share/doc/$name/LICENSE.artwork"
    fi
}

install_extension_project() {
    local source="$1" native="$2" target="$3"
    shift 3
    local configure_key
    configure_key="$(printf '%s\n' "$source" "$bindings" "$bindings_revision" "$PKG_CONFIG_PATH" "$@" |
        sha256sum | cut -d' ' -f1)"
    if [[ ! -f "$native/build.ninja" || "$(cat "$native/.plainroot-configure" 2>/dev/null || true)" != "$configure_key" ]]; then
        cmake -S "$source" -B "$native" -G Ninja \
            -D CMAKE_BUILD_TYPE=Release -D GODOT_CPP_DIR="$bindings" "$@"
        printf '%s\n' "$configure_key" > "$native/.plainroot-configure"
    fi
    cmake --build "$native" --parallel "$jobs"
    cmake --install "$native" --prefix "$target"
    refresh_export_libraries "$target"
}

build_extension_project() {
    install_extension_project "$@"
    import_project "$3"
}

prepare_relay() {
    local target="$1"
    prepare
    build_extension_project "$bridge" "$build/godot-bridge-native" "$target"
}

check_wayland() (
    local mode="$1" run_dir scenario trace status
    local startup_ok=0 runtime_ok=0 probe_failed=0
    local flags=()
    prepare_editor
    run_dir="$(mktemp -d "$build/godot-wayland.XXXXXX")"
    mkdir -p -- "$run_dir"/{project,config,data,cache}
    cp -- "$root/tests/godot-wayland/"{project.godot,window_modes.gd} "$run_dir/project/"
    export XDG_CONFIG_HOME="$run_dir/config" XDG_DATA_HOME="$run_dir/data"
    export XDG_CACHE_HOME="$run_dir/cache" WAYLAND_DEBUG=client
    unset DISPLAY
    ulimit -c 0
    printf 'Godot %s\nWayland traces: %s\n' "$("$editor" --version)" "$run_dir"

    for scenario in startup-fullscreen runtime-fullscreen runtime-maximized-fullscreen \
        runtime-minimize runtime-maximized-minimize; do
        trace="$run_dir/$scenario.log"
        flags=()
        case "$scenario" in
            startup-fullscreen) flags+=(--fullscreen) ;;
            runtime-maximized-*) flags+=(--maximized) ;;
        esac
        status=0
        timeout --kill-after=3s 15s "$editor" --display-driver wayland --audio-driver Dummy \
            --path "$run_dir/project" --script res://window_modes.gd \
            "${flags[@]}" -- "$scenario" > "$trace" 2>&1 || status=$?
        if ((status)); then
            printf 'error: %s probe exited %d. See %s\n' "$scenario" "$status" "$trace" >&2
            probe_failed=1
            continue
        fi
        if ! grep -E "^PROBE $scenario initial driver=Wayland " "$trace" ||
            ! grep -E "^PROBE $scenario final driver=Wayland " "$trace"; then
            printf 'error: %s probe did not report both Wayland states\n' "$scenario" >&2
            probe_failed=1
            continue
        fi
        grep -E -- '-> xdg_toplevel#[0-9]+\.(set_fullscreen|unset_fullscreen|set_maximized|unset_maximized|set_minimized)\(' "$trace" || true
        if [[ "$scenario" == runtime-maximized-* ]] &&
            ! grep -q "^PROBE $scenario initial driver=Wayland mode=maximized " "$trace"; then
            printf '%s initial maximized state unconfirmed\n' "$scenario"
            continue
        fi
        case "$scenario" in
            *-fullscreen)
                if grep -q "^PROBE $scenario final driver=Wayland mode=fullscreen " "$trace" &&
                    grep -Eq -- '-> xdg_toplevel#[0-9]+\.set_fullscreen\(' "$trace"; then
                    printf '%s confirmed\n' "$scenario"
                    case "$scenario" in
                        startup-fullscreen) startup_ok=1 ;;
                        runtime-fullscreen) runtime_ok=1 ;;
                    esac
                else
                    printf '%s transition unconfirmed\n' "$scenario"
                fi
                ;;
            *-minimize)
                if grep -Eq -- '-> xdg_toplevel#[0-9]+\.set_minimized\(' "$trace"; then
                    printf '%s request sent\n' "$scenario"
                else
                    printf '%s request absent\n' "$scenario"
                fi
                ;;
        esac
    done
    if ((probe_failed)); then
        return 1
    fi
    if [[ "$startup_ok" != 1 || ( "$mode" == strict && "$runtime_ok" != 1 ) ]]; then
        printf 'error: fullscreen qualification failed\n' >&2
        return 1
    fi
)

case "${1:-}" in
    build)
        [[ "$#" == 1 ]] || { usage >&2; exit 2; }
        prepare
        build_project
        ;;
    build-if-needed|test|stage)
        [[ "$#" == 1 ]] || { usage >&2; exit 2; }
        prepare
        prepare_snake
        case "$1" in
            test) test_project "$project" en "$project/../tests/godot-smoke.gd" ;;
            stage) stage_project "$project" plainroot-snake plainroot-snake-godot ;;
        esac
        ;;
    stage-demo)
        [[ "$#" == 1 ]] || { usage >&2; exit 2; }
        prepare
        build_extension_project "$bridge" "$build/godot-bridge-native" "$bridge/demo"
        stage_project "$bridge/demo" plainroot-godot-demo
        ;;
    build-blocks|test-blocks|stage-blocks|run-blocks|build-breaker|test-breaker|stage-breaker|run-breaker)
        action="${1%-*}"
        game="${1##*-}"
        target="$root/plainroot-$game/godot"
        native="$build/$game-godot-native"
        shift
        engine_args=()
        if [[ "$action" == run ]]; then
            game_locale_args
        else
            [[ "$#" == 0 ]] || { usage >&2; exit 2; }
        fi
        prepare
        build_extension_project "$target/native" "$native" "$target" -D PLAINROOT_GODOT_DIR="$bridge"
        case "$action" in
            test)
                if [[ "$game" == breaker ]]; then
                    ctest --test-dir "$native" --output-on-failure
                fi
                for locale in en de ru ar he; do
                    test_project "$target" "$locale" "$target/../tests/smoke.gd"
                done
                ;;
            stage) stage_project "$target" "plainroot-$game" ;;
            run) exec "$editor" --path "$target" --display-driver wayland "${engine_args[@]}" "$@" ;;
        esac
        ;;
    build-relay|test-relay|stage-relay|run-relay)
        action="${1%-*}"
        target="$root/plainroot-relay/godot"
        shift
        if [[ "$action" == run ]]; then
            game_locale_args
        else
            [[ "$#" == 0 ]] || { usage >&2; exit 2; }
        fi
        prepare_relay "$target"
        case "$action" in
            test)
                for locale in en de ru ar he it; do
                    test_project "$target" "$locale" "$target/tests/smoke.gd"
                done
                ;;
            stage) stage_project "$target" plainroot-relay ;;
            run) exec "$editor" --path "$target" --display-driver wayland "${engine_args[@]}" "$@" ;;
        esac
        ;;
    build-dascapital|test-dascapital|stage-dascapital|run-dascapital)
        action="${1%-*}"
        target="$root/plainroot-dascapital/godot"
        native="$build/dascapital-godot-native"
        core="$root/CapitalismGameCore"
        shift
        if [[ "$action" == run ]]; then
            game_locale_args
        else
            [[ "$#" == 0 ]] || { usage >&2; exit 2; }
        fi
        prepare
        install_extension_project "$target/native" "$native" "$target" \
            -D PLAINROOT_GODOT_DIR="$bridge" -D CAPITALISM_CORE_DIR="$core"
        install -Dm644 "$core/godot/assets/models/timber_factory.glb" "$target/assets/timber_factory.glb"
        import_project "$target"
        case "$action" in
            test)
                cmake --build "$native" --parallel "$jobs" --target simulation_runner
                export DASCAPITAL_SMOKE_CLI="$native/capitalism-core/simulation_runner"
                for locale in en de ru ar he; do
                    test_project "$target" "$locale" "$target/tests/smoke.gd"
                done
                ;;
            stage) stage_project "$target" plainroot-dascapital ;;
            run) exec "$editor" --path "$target" --display-driver wayland "${engine_args[@]}" "$@" ;;
        esac
        ;;
    demo)
        shift
        game_locale_args
        prepare
        build_extension_project "$bridge" "$build/godot-bridge-native" "$bridge/demo"
        exec "$editor" --path "$bridge/demo" --display-driver wayland "${engine_args[@]}" "$@"
        ;;
    run)
        shift
        engine_args=()
        if [[ "${1:-}" == --fullscreen ]]; then
            engine_args+=(--fullscreen)
            shift
        fi
        case "${PLAINROOT_LOCALE:-system}" in
            system) ;;
            en|de|ru|ar|he|it) engine_args+=(--language "$PLAINROOT_LOCALE") ;;
            *) printf 'error: unsupported Snake locale: %s\n' "$PLAINROOT_LOCALE" >&2; exit 2 ;;
        esac
        prepare
        prepare_snake
        exec "$editor" --path "$project" --display-driver wayland "${engine_args[@]}" -- "$@"
        ;;
    check-wayland)
        check_mode="${2:-report}"
        [[ "$#" -le 2 && ( "$check_mode" == report || "$check_mode" == strict ) ]] || { usage >&2; exit 2; }
        check_wayland "$check_mode"
        ;;
    *) usage >&2; exit 2 ;;
esac
