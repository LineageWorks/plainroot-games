# Plainroot Games

Plainroot Games is the workspace for Linux and Wayland game projects. Godot
provides game windows, input, rendering, menus, and Linux exports. Each
game owns its scenes and rules. Plainroot libraries are available through
GDExtensions.

## Workspace projects

- `plainroot-snake` is the first game, with a C++ simulation and Godot scenes.
- `plainroot-blocks` is a standalone circuit-themed falling-block game.
- `plainroot-breaker` is a standalone circuit-themed brick breaker with eight stages.
- [Plainroot Relay](https://github.com/LineageWorks/plainroot-relay) starts with Fan Bench, a circuit-building puzzle.
- [DasCapital](https://github.com/LineageWorks/plainroot-dascapital) is a 3D production and market game.
- [`CapitalismGameCore`](CapitalismGameCore/README.md) is a headless C++ factory
  and market simulation with a command-line scenario runner.
- `plainroot-godot` provides shared preferences, theme tokens, and a
  Godot binding for local high scores. It also contains a small 3D integration demo.
- [`plainroot-game-scores`](plainroot-game-scores/README.md) provides the
  native score library for games, Toolkit applications, and other consumers.

[`plainroot-game-engine`](https://github.com/LineageWorks/plainroot-game-engine)
is deprecated and retained as a historical reference. Games use Godot for
2D and 3D, with `plainroot-godot` for shared Plainroot integration.

## Build and run

Initialize the pinned submodules and build the sibling `plainroot-api`
workspace first. The Games build prepares the pinned Godot editor and C++
bindings. It uses CMake and Ninja for game extensions and the API
workspace's Meson build metadata for Plainroot libraries.

```sh
git submodule update --init --recursive
just build
just test
just run-snake
just --set locale he run-snake
just stage
.stage/usr/bin/plainroot-snake
```

`just test` runs the Snake scene headlessly. `just stage` exports the Linux
game with its Godot runtime and required Plainroot libraries into
`.stage/usr`. The workspace also accepts the earlier
`build-snake-godot`, `run-snake-godot`, and `stage-snake-godot` recipe names.

Use `just run-blocks` for Plainroot Blocks, `just test-blocks` for its gameplay
and locale smoke tests, and `just stage-blocks` to export it to
`.stage/usr/bin/plainroot-blocks`.

Use `just run-breaker` to play Plainroot Breaker, `just test-breaker` to
exercise the native rules and localized game, and `just stage-breaker` to
export it to `.stage/usr/bin/plainroot-breaker`.

Use `just run-relay` to open the Fan Bench workbench, `just test-relay` to
check the circuit and localized UI, and `just stage-relay` to export the
Linux game. Relay follows the active Plainroot theme through the shared
`plainroot-godot` extension.

Use `just build-scores`, `just test-scores`, and `just stage-scores` to
build, test, and install the native score library independently of Godot.

Use `just --set fullscreen true run-snake` to start fullscreen. All game launch recipes accept
`--set locale` or the
`PLAINROOT_LOCALE` environment variable while the game's language is set to
System default. Use Options to save the game's language and movement keys.

Set `PLAINROOT_GAMES_API_ROOT`, `PLAINROOT_GAMES_API_BUILD_ROOT`,
`PLAINROOT_GAMES_BUILD_ROOT`, or `PLAINROOT_GAMES_STAGE_ROOT` to override
workspace directories. Set `PLAINROOT_REBUILD=0` to reuse a prepared build
when testing, running, or staging.

The sibling `plainroot-scripts` checkout provides the repository commands.
Set `PLAINROOT_SCRIPTS_ROOT` to use another location. Use `just status` to
inspect the component pins and `PLAINROOT_UPDATE_REPOS=1 just update` to
update them.

## Documentation

- [Godot integration, export, and Wayland checks](docs/godot-integration.md)
- [Historical roadmap for the original runtime](docs/roadmap.md)
- [Original runtime architecture](docs/architecture.md)
- [Original runtime UI roadmap](docs/in-game-ui-roadmap.md)

## License

The workspace scripts, build files, and accompanying workspace documentation are
licensed under the [MIT License](LICENSE). Each component retains its own license.
