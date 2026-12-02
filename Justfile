set shell := ["bash", "-euo", "pipefail", "-c"]

shared_scripts := env_var_or_default("PLAINROOT_SCRIPTS_ROOT", "../plainroot-scripts")
fullscreen := "false"
godot_window_flag := if fullscreen == "true" { "--fullscreen" } else { "" }

[group("help")]
default:
    @just --list

[group("build")]
build:
    ./scripts/workspace.sh build

[group("build")]
build-snake-godot:
    ./scripts/godot-pilot.sh build

[group("tests")]
test:
    ./scripts/workspace.sh test

[group("tests")]
check-godot-wayland mode="report":
    ./scripts/godot-pilot.sh check-wayland {{quote(mode)}}

[group("staged")]
stage:
    ./scripts/workspace.sh stage
    if [[ "${PLAINROOT_STAGE_GODOT:-0}" == 1 ]]; then ./scripts/godot-pilot.sh stage; fi

[group("staged")]
stage-snake-godot:
    ./scripts/godot-pilot.sh stage

[group("staged")]
stage-godot-demo:
    ./scripts/godot-pilot.sh stage-demo

[group("apps")]
run-snake:
    ./scripts/run-snake.sh

[group("apps")]
run-snake-godot:
    ./scripts/godot-pilot.sh run {{godot_window_flag}}

[group("apps")]
run-godot-demo:
    ./scripts/godot-pilot.sh demo {{godot_window_flag}}

[group("repos")]
update:
    {{quote(shared_scripts / "bin/update-repos-if-requested")}} .

[group("repos")]
status:
    {{quote(shared_scripts / "bin/workspace-repos")}} . status

[group("repos")]
push:
    {{quote(shared_scripts / "bin/workspace-repos")}} . push
