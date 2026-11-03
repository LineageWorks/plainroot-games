# Plainroot Games

Plainroot Games is an independent project root for a small 2D game runtime and
the games built with it. It is a sibling of `plainroot-desktop`, not a desktop
subproject. Game code and engine decisions belong here; shared Plainroot
libraries may be consumed through explicit, stable interfaces when they fit.

The first goal is an engine suitable for small indie 2D games, validated by
separate Snake and Tetris games. These games should guide the runtime API so it
stays useful without growing into a large general-purpose engine before there
is a need.

## Proposed first slice

- A game-owned update loop with fixed simulation steps and display-paced draws.
- Keyboard actions, including predictable repeat behavior for Tetris.
- A small 2D drawing API for rectangles, sprites, text, layers, and a camera.
- Basic asset loading and game states such as menu, playing, paused, and game
  over.
- Snake first, then Tetris as a second API check.

The first implementation targets Linux and Wayland in C++. It reuses
`plainroot-wayland`, `plainroot-render`, and `plainroot-gfx-vulkan` from the
neighboring `plainroot-desktop` workspace as explicit dependencies. The game
runtime does not depend on `plainroot-ui` or `plainroot-toolkit`.

## Build and run

Build the desktop workspace libraries first, then run:

```sh
./scripts/build.sh
./scripts/run-snake.sh
```

The scripts use the sibling `plainroot-desktop/build` tree by default. Set
`PLAINROOT_GAMES_DESKTOP_ROOT` or `PLAINROOT_GAMES_BUILD_ROOT` to override the
workspace or this project's build directory. Snake moves with the arrow keys;
press Space or Enter to restart after a collision.

The runtime currently provides fixed-step updates, compositor-paced drawing,
keyboard events, and a rectangle canvas. Text, images, audio, and Tetris are
later roadmap work.

See the [roadmap](docs/roadmap.md) and [architecture notes](docs/architecture.md).

## Project boundary

This project remains independently buildable and versioned. It does not own
desktop settings, Plainroot UI widgets, or desktop application lifecycle.
`plainroot-toolkit` may be useful for non-game windows or settings surfaces, but
the game loop and in-game presentation should not depend on the MD3 UI toolkit.

## Documentation

- [Roadmap](docs/roadmap.md)
- [Architecture notes](docs/architecture.md)
