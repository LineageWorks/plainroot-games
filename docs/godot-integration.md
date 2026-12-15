# Godot integration

Godot is the Plainroot Games engine for Linux and Wayland and the runtime for
Snake. The separate [`plainroot-game-engine`](https://github.com/LineageWorks/plainroot-game-engine)
repository is deprecated and retained as a historical reference. The original
C++ host is available in the Snake repository's history. Snake's C++ board
model continues as a game-specific GDExtension. New games use Godot and can
share preferences and theme integration through `plainroot-godot`.

## 1. Pin the toolchain

The workspace uses the official Godot `4.8.stable.official.6b1d9928d` editor, the
matching Linux x86-64 release template, and
`godot-cpp` at `327ba4aadfd28837d46d7524e8e69283b9af0c62`. The Just helper
downloads the editor and template archives and verifies their SHA-256
digests. It checks out the exact binding revision and keeps the toolchain
and export cache in the Games build tree. The release export validates the
editor and template versions before packaging.

A local development editor can be selected with `PLAINROOT_GODOT`. Release
exports use the official stable editor. Qualify the editor, templates, and
binding API together when advancing the version. Export templates are cached
by release, so upgrading an existing checkout preserves the RC1 cache.

- [Official Godot 4.8 stable artifacts](https://github.com/godotengine/godot-builds/releases/tag/4.8-stable)

### Export notices

Each Linux export installs its notices under `usr/share/licenses/<game>/`.
The directory contains the game's license and those of its bundled Plainroot
libraries, bridge, and Godot C++ bindings. Godot's license, contributor list,
and third-party notices are in the `godot/` subdirectory. Their source
revision is recorded beside the vendored files. Refresh the notices when
updating the pinned editor and templates.
[Godot distribution notices](https://docs.godotengine.org/en/stable/about/complying_with_licenses.html)

- [Pinned godot-cpp source](https://github.com/godotengine/godot-cpp/tree/327ba4aadfd28837d46d7524e8e69283b9af0c62)

## 2. Keep Snake rules in C++

The Snake GDExtension compiles the existing C++ board model.
The model owns fixed-step movement, turn validation, food placement,
collision, score, and elapsed play time. Godot owns scene layout, sprite
drawing, windowing, input, and menus. The game uses the v6 Plainroot circuit
atlases and retains the original movement and language preferences file.
The Godot host supports live switching among English, German, Italian,
Russian, Arabic, and Hebrew, with RTL menu layout for Arabic and
Hebrew. Movement directions remain relative to the game board.

## 3. Share services through plainroot-godot

The independent `plainroot-godot` extension exposes typed game preferences
and semantic UI tokens for built-in and active desktop themes. Snake follows
Plainroot Appearance at startup and during play. Each game owns its
preference keys and decides where to apply the tokens. The 3D demo and
Snake build against the same extension sources. The contract keeps Godot
window and renderer types out of the underlying Plainroot libraries.
See the extension's README for the preferences and token contracts.

## 4. Use Godot Controls for production menus

The Snake pause prototype hosts a small `plainroot-ui` tree inside a Godot
Control and translates its rectangle and shaped-glyph commands into the
same Godot canvas. Set `PLAINROOT_GODOT_PROBE_FONT` to an absolute TrueType
font path to enable it for the pause screen. A font with Arabic and Hebrew
coverage is needed for the RTL comparison.

Both pause menus rendered at 390×844, 768×1024, and 1366×768 in English,
Arabic, and Hebrew. The prototype produced shaped menu text and activated
Resume with Tab and Enter. Its renderer implements the commands used by
that menu and exposes one host Control. Godot Controls provide built-in
focus, widget accessibility roles, text layout, popup handling, and editor
tooling. Their broader behavior makes them the primary game UI path.
Keep the bridge experimental and use Plainroot tokens in Godot Controls.
This comparison covered layout, text, and keyboard behavior. Screen-reader
behavior needs its own verification.

## 5. Export and verify on Hyprland

From the Games root, with the sibling Plainroot API libraries built:

```sh
just build
just test
just run-snake
just stage
.stage/usr/bin/plainroot-snake
```

The launcher resolves the Godot executable, adjacent `.pck`, and extension
libraries in the stage tree. The staged game was verified with the API build
library path and X11 display removed.

The native Wayland Snake run exercised Start, pause and resume, Options,
both movement schemes, all five locales, game over, restart, and Exit. In
nested Hyprland, the staged executable received 125% fractional scaling
and lost and regained keyboard focus on a workspace round trip.

The Godot 4.8 stable stage passed all six test recipes and all seven
stage recipes. All six relocated exports started headlessly and passed
the scripted native Wayland checks. The separate window-mode probe
started fullscreen with `--fullscreen` on Labwc and Hyprland. The
games start windowed by default.
[Plainroot Games #1](https://github.com/LineageWorks/plainroot-games/issues/1)

The window-mode check can run from a native Wayland session without
building the games or their extensions.

```sh
just check-godot-wayland
just check-godot-wayland strict
PLAINROOT_GODOT=/path/to/godot just check-godot-wayland
```

The default report requires a working startup fullscreen transition and
records the runtime results. Strict mode also requires a successful
runtime fullscreen transition from the compositor's default window state.
The report includes additional fullscreen and minimize runs started with
`--maximized`. It prints the starting mode and records whether the
compositor supplied the requested maximized state. Each scenario has a
separate protocol trace. The report continues through later cases after a
process error and returns a failure status at the end.

Godot 4.8 stable entered runtime fullscreen from windowed and maximized
states on Labwc 0.20.3. It sent the minimize request in both starting
states. On private Hyprland 0.57.2 and the tested 0.57.0 source build, the
engine sent `unset_maximized` and kept reporting a maximized window.
It stopped before sending `set_fullscreen`. A direct xdg-shell client sent
`set_fullscreen` from the maximized state and received fullscreen
configuration on both builds. Both Hyprland builds advertised fullscreen
and omitted minimize. The pinned engine's window-mode code explains why
the fullscreen request stops at the earlier state.
[Godot fullscreen issue](https://github.com/godotengine/godot/issues/121457) ·
[Pinned Wayland implementation](https://github.com/godotengine/godot/blob/6b1d9928d/platform/linuxbsd/wayland/wayland_thread.cpp#L4890-L5009)

All six installed exports entered fullscreen when launched with
`--fullscreen` on private Hyprland 0.57.2. The startup path covered Snake,
Blocks, Breaker, Relay, DasCapital, and the 3D demo.

## 6. Verify 3D

```sh
just run-godot-demo
just --set locale he run-godot-demo
just stage-godot-demo
.stage/usr/bin/plainroot-godot-demo --rendering-method forward_plus
```

The independent demo uses both shared services to color a rotating cube
and persist its light/dark toggle. The source project and the staged export
ran with native Wayland and Vulkan Forward+ on a GeForce MX250. The source
test checked visible moving geometry, the changed material color, and the
saved preference.

Physical controller checks and runtime Wayland window modes remain release follow-ups.

## Plainroot Blocks

Plainroot Blocks uses the same pinned toolchain, export workflow, and shared
theme extension. The game's C++ model owns the board and rules, while its
Godot scene draws the circuit tiles and timed row-clear pulse. The workspace
provides `run-blocks`, `test-blocks`, and `stage-blocks` Just recipes.
