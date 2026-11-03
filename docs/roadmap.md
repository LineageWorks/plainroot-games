# Plainroot Games Roadmap

This workspace develops a minimal 2D runtime alongside separate game projects.
Each stage should produce a playable game before adding more general engine
features.

## Stage 0: initial target (decided)

- Target Linux/Wayland, using `plainroot-wayland` for window and input
  lifecycle.
- Implement the runtime and game API in C++.
- Reuse `plainroot-render` for backend-neutral 2D draw commands and
  `plainroot-gfx-vulkan` for Vulkan presentation.
- Keep `plainroot-ui` and `plainroot-toolkit` out of the game loop and in-game
  presentation path.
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

## Stage 3: the plainroot-tetris project

- Implement a board, piece rotation, lock delay or immediate locking, line
  clearing, score, pause, and restart.
- Validate key repeat and edge-triggered actions such as rotate and hard drop.
- Use the game to evaluate sprite/shape batching and timing behavior.

## Stage 4: proven 2D features

Add only features demonstrated by the games developed in this workspace or a
concrete next game:
sprite sheets, animation, gamepad actions, audio effects, tile maps, simple
collision helpers, and save data.

## Stage 5: tools and scripting

Evaluate Lua scripting, hot reload, and a visual editor after the runtime and
content model have been exercised by multiple games. Keep these tools optional
for games that do not need them.

## Not in the first slice

No general-purpose ECS, physics engine, network stack, visual editor, or
embedded scripting requirement. Revisit each only when a game needs it.
