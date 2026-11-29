set shell := ["bash", "-euo", "pipefail", "-c"]

shared_scripts := env_var_or_default("PLAINROOT_SCRIPTS_ROOT", "../plainroot-scripts")

[group("help")]
default:
    @just --list

[group("build")]
build:
    ./scripts/workspace.sh build

[group("tests")]
test:
    ./scripts/workspace.sh test

[group("staged")]
stage:
    ./scripts/workspace.sh stage

[group("apps")]
run-snake:
    ./scripts/run-snake.sh

[group("repos")]
update:
    {{quote(shared_scripts / "bin/update-repos-if-requested")}} .

[group("repos")]
status:
    {{quote(shared_scripts / "bin/workspace-repos")}} . status

[group("repos")]
push:
    {{quote(shared_scripts / "bin/workspace-repos")}} . push
