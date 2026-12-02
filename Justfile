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

alias build-snake-godot := build

[group("tests")]
test:
    ./scripts/workspace.sh test

[group("tests")]
check-godot-wayland mode="report":
    ./scripts/godot-pilot.sh check-wayland {{quote(mode)}}

[group("staged")]
stage:
    ./scripts/workspace.sh stage

alias stage-snake-godot := stage

[group("staged")]
stage-godot-demo:
    ./scripts/godot-pilot.sh stage-demo

[group("apps")]
run-snake:
    ./scripts/run-snake.sh {{godot_window_flag}}

alias run-snake-godot := run-snake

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
