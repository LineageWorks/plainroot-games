# Plainroot Games

Plainroot Games is the workspace root for the game engine and first-class game
projects. It is a sibling of `plainroot-desktop`, not a desktop subproject.
Game code and engine decisions belong here; shared Plainroot libraries may be
consumed through explicit interfaces when they fit.

Clone the workspace and its component repositories with:

```sh
git clone --recurse-submodules git@github.com:LineageWorks/plainroot-games.git
```

Plainroot Games targets indie games on Linux and Wayland. The
[Godot integration pilot](docs/godot-integration.md) sets the direction for
new 2D and 3D games. The original native Snake build and engine remain
available as working references.

## Workspace projects

- `plainroot-game-engine`: the original C++ runtime and game-facing 2D API.
- `plainroot-snake`: Snake, with native and Godot hosts sharing its C++ simulation.
- `plainroot-godot`: shared GDExtension and a small independent 3D integration demo.
- `plainroot-tetris`: a planned second game project.

The original runtime targets Linux and Wayland in C++. It reuses
`plainroot-wayland`, `plainroot-render`, `plainroot-gfx-vulkan`, and
`plainroot-ui` from the neighboring `plainroot-api` workspace as explicit
dependencies. The game runtime hosts `plainroot-ui` in the existing game
window. It does not use `plainroot-toolkit` for the game loop or create a
second application lifecycle.

## Build and run

Build the API workspace libraries first, and make the sibling
`plainroot-scripts` checkout available. Set `PLAINROOT_SCRIPTS_ROOT` to use
another location. Then run:

```sh
just build
just test
just stage
just run-snake
```

The workspace consumes the sibling `plainroot-api/build` tree and keeps its own
build and stage trees. Set `PLAINROOT_GAMES_API_ROOT`,
`PLAINROOT_GAMES_API_BUILD_ROOT`, `PLAINROOT_GAMES_BUILD_ROOT`, or
`PLAINROOT_GAMES_STAGE_ROOT` to override them. `just stage` installs game
artifacts under `.stage/usr` without modifying the host system. Snake moves
with the arrow keys; press Space or Enter to restart after a collision.
Before configuration, the workspace verifies that each Plainroot package's
metadata points into the selected API build tree; stale or host-installed
Plainroot packages are rejected.

Use `just status` to inspect this root and its component pins, `just update`
with `PLAINROOT_UPDATE_REPOS=1` to update submodules, and `just push` to publish
eligible local commits.

The engine currently provides fixed-step updates, compositor-paced drawing,
keyboard events, rectangles, and uploaded RGBA images with sprite-sheet UVs.
The [in-game UI roadmap](docs/in-game-ui-roadmap.md) describes the new shared
UI adapter and the Snake start/pause/options flow. Audio and the separate
Tetris project are later roadmap work. Snake uses `plainroot-image` to decode
and display its bundled sprite sheet.

See the [roadmap](docs/roadmap.md) and [architecture notes](docs/architecture.md).

## Godot pilot

Run `just run-snake-godot` for the Godot game, `just stage-snake-godot`
for its Linux export, or `just run-godot-demo` for the 3D integration demo.
Use `just --set fullscreen true run-snake-godot` or
`just --set fullscreen true run-godot-demo` to start fullscreen.
The pilot guide records the pins, test results, and adoption decision.

## Project boundary

This project remains independently buildable and versioned. It does not own
desktop settings or the desktop application lifecycle. The original game runtime
depends on the reusable `plainroot-ui` widget library for in-game menus and
controls; the engine owns only the adapter that embeds those widgets into its
own game window and render loop. `plainroot-toolkit` remains a future option
for host integration, not a game loop dependency.

## Documentation

- [Godot integration pilot](docs/godot-integration.md)
- [Roadmap](docs/roadmap.md)
- [Architecture notes](docs/architecture.md)
- [In-game UI roadmap](docs/in-game-ui-roadmap.md)
