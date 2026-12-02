# Godot integration pilot

Use Godot for new Plainroot 2D and 3D game development on Linux and Wayland.
Keep Snake's existing C++ executable and `plainroot-game-engine` as a
working reference. Develop Snake's Godot port on the `godot-pilot` branch.
Promote it to the default Snake launcher after qualifying the stable Godot
release and confirming the window behavior required by shipped games.

## 1. Pin the toolchain

The pilot uses the official Godot `4.8.rc1.official.7c97c2977` editor, the
matching Linux x86-64 release template, and
`godot-cpp` at `327ba4aadfd28837d46d7524e8e69283b9af0c62`. The Just helper
downloads the editor and template archives and verifies their SHA-256
digests. It checks out the exact binding revision and keeps the toolchain
and export cache in the Games build tree. The release export validates the
editor and template versions before packaging.

A local development editor can be selected with `PLAINROOT_GODOT`. Release
exports use the official RC1 editor. Update the editor, templates, binding
API, and recorded checksums together when qualifying another baseline.

- [Official Godot 4.8 RC1 artifacts](https://github.com/godotengine/godot-builds/releases/tag/4.8-rc1)
- [Pinned godot-cpp source](https://github.com/godotengine/godot-cpp/tree/327ba4aadfd28837d46d7524e8e69283b9af0c62)

## 2. Keep Snake rules in C++

The native executable and the Godot GDExtension compile the same C++ board
model. The model owns fixed-step movement, turn validation, food placement,
collision, score, and elapsed play time. Godot owns scene layout, sprite
drawing, windowing, input, and menus. The Godot board uses the existing
sprite atlas. The two hosts share the existing movement and language
preferences file. The Godot host supports live switching among English,
German, Russian, Arabic, and Hebrew, with RTL menu layout for Arabic and
Hebrew. Movement directions remain relative to the game board.

## 3. Share services through plainroot-godot

The independent `plainroot-godot` extension exposes typed game preferences
and Plainroot's built-in light and dark UI tokens. Each game owns its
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
just build-snake-godot
just run-snake-godot
just stage-snake-godot
.stage/usr/bin/plainroot-snake-godot
```

`PLAINROOT_STAGE_GODOT=1 just stage` adds the Godot Snake executable to the
standard Games stage. The launcher resolves the executable, adjacent
`.pck`, and extension libraries in the stage tree. The staged game was
verified with the API build library path and X11 display removed.

The native Wayland Snake run exercised Start, pause and resume, Options,
both movement schemes, all five locales, game over, restart, and Exit. In
nested Hyprland, the staged executable received 125% fractional scaling
and lost and regained keyboard focus on a workspace round trip. The RC1
window-mode probe reproduced the runtime fullscreen and minimize
limitations. Starting with `--fullscreen` worked. Keep the game windowed
by default and track the two runtime behaviors in
[Plainroot Games #1](https://github.com/LineageWorks/plainroot-games/issues/1).

The window-mode check can run from a native Wayland session without
building the games or their extensions.

```sh
just check-godot-wayland
just check-godot-wayland strict
PLAINROOT_GODOT=/path/to/godot just check-godot-wayland
```

The default report requires a working startup fullscreen transition and
records the two runtime results. Strict mode also requires a successful
runtime fullscreen transition. The minimize result records whether Godot
sent the Wayland request. Hyprland can omit minimize from its advertised
capabilities, so minimize remains informational. The command prints the
Godot version and saves each protocol trace in a separate log under the
Games build tree.

On the pinned RC1, runtime fullscreen from the maximized state only sent
`unset_maximized`. Godot checks for a windowed state after that request
before sending the target mode. This matches the existing report in
[Godot #121457](https://github.com/godotengine/godot/issues/121457).

## 6. Verify 3D and decide the legacy engine's role

```sh
just run-godot-demo
just stage-godot-demo
.stage/usr/bin/plainroot-godot-demo --rendering-method forward_plus
```

The independent demo uses both shared services to color a rotating cube
and persist its light/dark toggle. The source project and the staged export
ran with native Wayland and Vulkan Forward+ on a GeForce MX250. The source
test checked visible moving geometry, the changed material color, and the
saved preference.

Keep `plainroot-game-engine` and the current native Snake recipe available
for maintenance and comparison. Direct new game development to Godot and
extract reusable behavior into `plainroot-godot` when another consumer can
exercise it. Treat stable engine qualification and the open window-mode
issue as the next checkpoints before promoting the Godot Snake launcher.
