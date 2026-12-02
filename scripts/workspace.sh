#!/usr/bin/env bash
set -euo pipefail

script_dir="$(cd -- "$(dirname -- "${BASH_SOURCE[0]}")" && pwd -P)"
if [[ "$#" != 1 ]]; then
    printf 'Usage: %s {build|build-if-needed|test|stage}\n' "${0##*/}" >&2
    exit 2
fi
case "$1" in
    build|build-if-needed|test|stage)
        exec "$script_dir/godot-pilot.sh" "$1"
        ;;
    *)
        printf 'Usage: %s {build|build-if-needed|test|stage}\n' "${0##*/}" >&2
        exit 2
        ;;
esac
