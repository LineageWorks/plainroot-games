# Plainroot Games

Plainroot Games is the workspace root for the game engine and first-class game
projects. It is a sibling of `plainroot-desktop`, not a desktop subproject.
Game code and engine decisions belong here; shared Plainroot libraries may be
consumed through explicit interfaces when they fit.

Clone the workspace and its component repositories with:

```sh
git clone --recurse-submodules git@github.com:LineageWorks/plainroot-games.git
```

The first goal is an engine suitable for small indie 2D games, developed
alongside separate Snake and Tetris game projects. Those games will shape the
runtime API without turning the engine into a large general-purpose framework
before there is a demonstrated need.

## Workspace projects

- `plainroot-game-engine`: reusable C++ runtime and game-facing 2D API.
- `plainroot-snake`: the first game project.
- `plainroot-tetris`: a planned second game project.

The first implementation targets Linux and Wayland in C++. It reuses
`plainroot-wayland`, `plainroot-render`, and `plainroot-gfx-vulkan` from the
neighboring `plainroot-desktop` workspace as explicit dependencies. The game
runtime does not depend on `plainroot-ui` or `plainroot-toolkit`.

## Build and run

Build the desktop workspace libraries first, then run:

```sh
just build
just stage
just run-snake
```

The workspace uses the sibling `plainroot-desktop/build` tree by default. Set
`PLAINROOT_GAMES_DESKTOP_ROOT`, `PLAINROOT_GAMES_BUILD_ROOT`, or
`PLAINROOT_GAMES_STAGE_ROOT` to override the desktop workspace, game build, or
staged install directory. `just stage` installs to `.stage/usr` without
modifying the host system. Snake moves with the arrow keys; press Space or
Enter to restart after a collision.

The engine currently provides fixed-step updates, compositor-paced drawing,
keyboard events, rectangles, and uploaded RGBA images with sprite-sheet UVs.
Text, audio, and the separate Tetris project are later roadmap work. Snake uses
`plainroot-image` to decode and display its bundled sprite sheet.

See the [roadmap](docs/roadmap.md) and [architecture notes](docs/architecture.md).

## Project boundary

This project remains independently buildable and versioned. It does not own
desktop settings, Plainroot UI widgets, or desktop application lifecycle.
`plainroot-toolkit` may be useful for non-game windows or settings surfaces, but
the game loop and in-game presentation should not depend on the MD3 UI toolkit.

## Documentation

- [Roadmap](docs/roadmap.md)
- [Architecture notes](docs/architecture.md)
