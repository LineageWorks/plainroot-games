# Original Plainroot Games Roadmap

This historical roadmap records the work that produced the original Snake
runtime. The C++ engine is deprecated. The
[Godot integration](godot-integration.md) records the active direction for
2D and 3D games.

## Stage 0: initial target (decided)

- Target Linux/Wayland, using `plainroot-wayland` for window and input
  lifecycle.
- Implement the runtime and game API in C++.
- Reuse `plainroot-render` for backend-neutral 2D draw commands and
  `plainroot-gfx-vulkan` for Vulkan presentation.
- Use `plainroot-ui` as the shared in-game widget and interaction layer. The
  game runtime hosts it in the game's existing window and render pass.
- Keep `plainroot-toolkit` out of the first in-game UI path. Its application
  lifecycle and window ownership are designed for desktop applications; a
  toolkit host integration can be reconsidered after the engine adapter has
  been exercised by more than one game.
- Start with logical surface coordinates, compositor-paced presentation, a
  fixed-step simulation, and keyboard input. Audio, packaging, scripting, and
  asset formats remain open until a game exercises those needs.

## Stage 1: runtime vertical slice

- Create the buildable engine skeleton and one runnable game target.
- Open a window, receive close and keyboard events, and maintain a fixed-step
  simulation clock.
- Draw a background and simple shapes with predictable logical-coordinate
  scaling.
- Keep input sampling, simulation updates, and drawing as separate steps.

## Stage 2: the plainroot-snake project

- Implement grid movement, turn queuing, food placement, collision, score, and
  restart.
- Keep all rules in the Snake game; add only reusable engine support that the
  game genuinely needs.
- Check deterministic updates with a fixed seed and controlled input.

## Stage 3: shared in-game UI and Snake menus

Before implementing more games, provide a small engine adapter over
`plainroot-ui`. Keep the game world renderer-neutral and draw UI commands after
world commands in the same window and frame.

1. **Document and settle the boundary.** Keep widget layout, focus, semantic
   theme roles, and common controls in `plainroot-ui`. Keep window lifecycle,
   event conversion, UI context lifetime, and render ordering in the game
   runtime. Keep game rules and screen-specific choices in each game. Do not
   introduce a second window, event loop, or toolkit application lifecycle.
2. **Add the runtime UI bridge.** Give games a supported way to build and own
   an in-game UI tree. Route keyboard, pointer, and scroll events to the UI
   before game controls; let unhandled events reach the game. Re-layout after
   configure/resize, use the active locale's text direction, and draw UI above
   the game world. Preserve fixed-step simulation and compositor-paced frames.
3. **Add an explicit quit path.** Let a game request application exit through
   the runtime contract, while a window close continues to exit immediately.
4. **Build the Snake screen flow.** Start at a title screen with Start,
   Options, and Exit. Escape pauses an active game; Resume returns to the
   exact game state. Escape/back from Options returns to the preceding screen.
   Keep the movement accumulator and elapsed play time stopped while paused.
5. **Add options.** Provide editable movement bindings and a language selector
   limited to languages with complete Snake catalogs. Persist game-specific
   options under the Plainroot user configuration directory. Make locale
   changes and layout direction behavior explicit in the UI; the current
   `plainroot-i18n` ABI selects one message locale per process, so live locale
   switching requires either a restart flow or a future locale-aware message
   API. Choose and document the smallest safe behavior during implementation.
6. **Verify the shared boundary.** Build and stage the workspace, then check
   title, pointer and keyboard activation, pause/resume, options, back, exit,
   resize, and locale direction in Snake. Validate the baseline Material 3
   composition at phone (390x844), tablet (768x1024), and laptop (1366x768)
   sizes. Record remaining gaps before Tetris adopts the adapter.

### In-game UI design constraints

- Use the existing game window and draw stream; never create a nested desktop
  window for menus.
- Keep the adapter narrow and renderer-neutral in the public game API. The
  implementation may depend on `plainroot-ui`, but must not expose Wayland or
  Vulkan types to game logic.
- Match the game language's direction for menus and controls. Keep game-board
  coordinates and directional movement independent from reading direction.
- Keep menus usable with keyboard and pointer, provide visible focus, use
  semantic controls and labels, and keep touch targets practical on compact
  screens.
- Treat Material 3 as the visual baseline for typography, semantic colors,
  spacing, and component shapes. Preserve game-specific art and world
  rendering; this is not a requirement to redesign game art as widgets.

## Future game: the plainroot-tetris project

- Implement a board, piece rotation, lock delay or immediate locking, line
  clearing, score, pause, and restart.
- Validate key repeat and edge-triggered actions such as rotate and hard drop.
- Use the game to exercise Godot input, sprite batching, and timing behavior.

## Original runtime follow-up ideas

Add only features demonstrated by the games developed in this workspace or a
concrete next game:
sprite sheets, animation, gamepad actions, audio effects, tile maps, simple
collision helpers, and save data.

## Original runtime tools and scripting ideas

Evaluate Lua scripting, hot reload, and a visual editor after the runtime and
content model have been exercised by multiple games. Keep these tools optional
for games that do not need them.

## Not in the first slice

No general-purpose ECS, physics engine, network stack, visual editor, or
embedded scripting requirement. Revisit each only when a game needs it. Do not
make `plainroot-toolkit` a dependency of the game loop as part of this stage.
