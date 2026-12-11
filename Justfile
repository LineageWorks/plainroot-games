set shell := ["bash", "-euo", "pipefail", "-c"]

locale := env_var_or_default("PLAINROOT_LOCALE", "system")
shared_scripts := env_var_or_default("PLAINROOT_SCRIPTS_ROOT", "../plainroot-scripts")
fullscreen := "false"
godot_window_flag := if fullscreen == "true" { "--fullscreen" } else { "" }

[group("help")]
default:
    @just --list

[group("build")]
build:
    ./scripts/workspace.sh build

alias build-snake-godot := build

[group("build")]
build-blocks:
    ./scripts/godot-pilot.sh build-blocks

[group("build")]
build-breaker:
    ./scripts/godot-pilot.sh build-breaker

[group("build")]
build-relay:
    ./scripts/godot-pilot.sh build-relay

[group("build")]
build-dascapital:
    ./scripts/godot-pilot.sh build-dascapital

[group("build")]
build-scores:
    ./scripts/game-scores.sh build

[group("tests")]
test:
    ./scripts/workspace.sh test

[group("tests")]
test-blocks:
    ./scripts/godot-pilot.sh test-blocks

[group("tests")]
test-breaker:
    ./scripts/godot-pilot.sh test-breaker

[group("tests")]
test-relay:
    ./scripts/godot-pilot.sh test-relay

[group("tests")]
test-dascapital:
    ./scripts/godot-pilot.sh test-dascapital

[group("tests")]
test-scores:
    ./scripts/game-scores.sh test

[group("tests")]
check-godot-wayland mode="report":
    ./scripts/godot-pilot.sh check-wayland {{quote(mode)}}

[group("staged")]
stage:
    ./scripts/workspace.sh stage

alias stage-snake-godot := stage

[group("staged")]
stage-blocks:
    ./scripts/godot-pilot.sh stage-blocks

[group("staged")]
stage-breaker:
    ./scripts/godot-pilot.sh stage-breaker

[group("staged")]
stage-relay:
    ./scripts/godot-pilot.sh stage-relay

[group("staged")]
stage-dascapital:
    ./scripts/godot-pilot.sh stage-dascapital

[group("staged")]
stage-scores:
    ./scripts/game-scores.sh stage

[group("staged")]
stage-godot-demo:
    ./scripts/godot-pilot.sh stage-demo

[group("apps")]
run-snake:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/run-snake.sh {{godot_window_flag}}

alias run-snake-godot := run-snake

[group("apps")]
run-blocks:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/godot-pilot.sh run-blocks {{godot_window_flag}}

[group("apps")]
run-breaker:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/godot-pilot.sh run-breaker {{godot_window_flag}}

[group("apps")]
[positional-arguments]
run-relay *args:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/godot-pilot.sh run-relay {{godot_window_flag}} "$@"

[group("apps")]
[positional-arguments]
run-dascapital *args:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/godot-pilot.sh run-dascapital {{godot_window_flag}} "$@"

[group("apps")]
run-godot-demo:
    PLAINROOT_LOCALE={{quote(locale)}} ./scripts/godot-pilot.sh demo {{godot_window_flag}}

[group("repos")]
update:
    {{quote(shared_scripts / "bin/update-repos-if-requested")}} .

[group("repos")]
status:
    {{quote(shared_scripts / "bin/workspace-repos")}} . status

[group("repos")]
push:
    {{quote(shared_scripts / "bin/workspace-repos")}} . push
