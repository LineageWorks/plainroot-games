# Plainroot Games Architecture Notes

These notes describe the original C++ runtime used by native Snake. The
[Godot integration pilot](godot-integration.md) describes the selected
architecture for new games and the shared Plainroot extension.

## Ownership

- The runtime owns frame timing, input delivery, drawing submission, common
  asset access, and the lifecycle/host adapter for a `plainroot-ui` context.
- Each game owns its rules, state, levels, scoring, and user-facing game flow.
- Shared Plainroot libraries provide lower-level capabilities where their
  installed APIs fit; the games project must not reach into desktop internals.
- Game logic must not depend on Wayland or Vulkan types.
- `plainroot-ui` supplies reusable in-game widgets, focus and input behavior,
  layout, and semantic themes. It renders into the game's existing frame.
- `plainroot-toolkit` is not part of the initial game runtime; it may be
  evaluated later for host integration without transferring the game loop or
  game ownership to toolkit.

## First runtime seams

Keep these concepts distinct in the first implementation:

1. **Platform:** window lifecycle, display scale, keyboard and later gamepad
   events.
2. **Runtime:** fixed-step updates, frame pacing, input actions, and game
   lifecycle callbacks.
3. **World presentation:** coordinate spaces, camera, shapes, sprites, text,
   and ordered game layers.
4. **In-game UI:** `plainroot-ui` widgets, focus, input routing, theme roles,
   and overlay composition, hosted by the runtime after world rendering.
5. **Game:** game-specific state transitions, rules, and screen composition.

Start with one runtime library unless implementation experience demonstrates
that separate packages have independent consumers and stable boundaries.

## Rendering direction

Keep game-facing world draw commands independent of the graphics backend.
Inspect the current `plainroot-render` and `plainroot-gfx-vulkan` APIs before
deciding whether to extend them, adapt them, or add a game-specific 2D layer.
In-game world rendering needs batching and predictable frame pacing. Widget
layout and Material 3 component behavior belong to `plainroot-ui`; the runtime
adapts the UI output into the same render command list after world content.

The initial runtime uses a small game-facing canvas that translates simple
shapes and sprites into `plainroot-render` commands. The runtime owns the
Wayland surface provider and Vulkan renderer adapter. Game rules receive input
events, fixed simulation updates, a logical-coordinate canvas, and a
renderer-neutral in-game UI host; they see no Wayland or Vulkan types.

The game UI context is created and destroyed with the runtime window. The game
owns its widget tree and callbacks for the duration of that context. Runtime
input dispatch gives active UI controls first refusal, then forwards unhandled
events to game input. The runtime maintains UI layout on window size changes
and emits UI after the world in the same frame. UI callbacks and context
mutation stay on the window thread unless `plainroot-ui` adds a synchronized
contract.

## Open decisions

- Initial audio and font dependencies.
- Whether desktop `plainroot-toolkit` should host games later, after the direct
  `plainroot-ui` adapter is exercised by multiple games.
- Asset directory layout and packaging format.
- Whether scripting or another language binding is useful after the C++ API
  has been exercised by multiple games.
