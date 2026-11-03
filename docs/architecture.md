# Plainroot Games Architecture Notes

These are starting constraints, not a frozen API design. The first playable
game projects will validate the boundaries before the engine is split into
many libraries.

## Ownership

- The runtime owns frame timing, input delivery, drawing submission, and common
  asset access.
- Each game owns its rules, state, levels, scoring, and user-facing game flow.
- Shared Plainroot libraries provide lower-level capabilities where their
  installed APIs fit; the games project must not reach into desktop internals.
- Game logic must not depend on Wayland or Vulkan types.
- Desktop UI components are optional for settings or launch surfaces and are
  not the in-game UI model.

## First runtime seams

Keep these concepts distinct in the first implementation:

1. **Platform:** window lifecycle, display scale, keyboard and later gamepad
   events.
2. **Runtime:** fixed-step updates, frame pacing, input actions, and game
   lifecycle callbacks.
3. **2D presentation:** coordinate spaces, camera, shapes, sprites, text, and
   ordered layers.
4. **Game:** pure game-specific state transitions and rules.

Start with one runtime library unless implementation experience demonstrates
that separate packages have independent consumers and stable boundaries.

## Rendering direction

Keep game-facing draw commands independent of the graphics backend. Inspect the
current `plainroot-render` and `plainroot-gfx-vulkan` APIs before deciding
whether to extend them, adapt them, or add a game-specific 2D layer. In-game
rendering needs to support batching and predictable frame pacing; it should
not inherit widget layout or MD3 component behavior.

The initial runtime uses a small game-facing canvas that translates simple
shapes into `plainroot-render` commands. The runtime owns the Wayland surface
provider and Vulkan renderer adapter. Game rules receive key events, fixed
simulation updates, and a logical-coordinate canvas; they see no Wayland or
Vulkan types.

## Open decisions

- Initial audio and font dependencies.
- Asset directory layout and packaging format.
- Whether scripting or another language binding is useful after the C++ API
  has been exercised by multiple games.
