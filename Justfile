set shell := ["bash", "-euo", "pipefail", "-c"]

[group("help")]
default:
    @just --list

[group("build")]
build:
    ./scripts/workspace.sh build

[group("staged")]
stage:
    ./scripts/workspace.sh stage

[group("apps")]
run-snake:
    ./scripts/run-snake.sh
