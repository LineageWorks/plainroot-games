# In-Game UI Roadmap

This is the roadmap for the original C++ runtime. The current Godot
menu and theme design is in [Godot integration](godot-integration.md).

This document covers the shared menu and overlay path for games in
`plainroot-games`, beginning with Snake. The engine remains a game runtime;
desktop application lifecycle is not pulled into the game loop.

## Decision

Use `plainroot-ui` directly for in-game menus, options, common controls, focus,
and semantic Material 3 styling. The game engine hosts one UI context in the
existing game window, routes input to it, and emits its commands after the game
world in the same frame. A game owns the contents and state of its screens.

Do not use `plainroot-toolkit` as a second window or event loop. After this
adapter is proven in Snake and another game, evaluate whether toolkit can
provide host services without taking over game presentation or simulation.

## Ownership and boundaries

| Concern | Owner |
| --- | --- |
| Wayland window, event pump, fixed-step clock, frame scheduling | game engine |
| UI context lifetime, input conversion, resize layout, render ordering | game engine adapter |
| widgets, focus navigation, component behavior, semantic theme roles | `plainroot-ui` |
| title/pause/options screen state and game actions | individual game |
| game-specific configuration and persistence | individual game, using shared config APIs when practical |
| desktop theme selection and persistent desktop preferences | Plainroot desktop settings services |

Public game APIs must not expose Wayland or Vulkan types. Do not make Snake's
menu model, input bindings, or state transitions engine policy.

## Phased implementation

### Phase 0: settle and document the architecture

- Replace the earlier “no `plainroot-ui` in-game” decision.
- Keep `plainroot-toolkit` host integration deferred.
- Define UI input precedence, resource lifetime, resize behavior, and exit
  handling before adding screen widgets.

**Complete when:** workspace README, architecture notes, and this roadmap agree.

### Phase 1: engine UI adapter

**Status:** Implemented; workspace build and stage succeed, and the user
confirms the game scene is visible and keyboard pause/resume works. Pointer,
resize, and remaining screen-flow checks stay in Phase 4.

- Add a renderer-neutral game-facing UI host or callbacks backed by
  `plainroot-ui`.
- Create and destroy the UI context with the Wayland game window.
- Supply the active locale, text direction, font fallback faces, and semantic
  theme at context creation.
- Route key down/up, pointer move/down/up, pointer leave/focus loss, and scroll
  events into the UI context. Forward unhandled keyboard events to the game.
- Keep pointer coordinates in logical top-left UI units. Convert keysyms and
  modifiers to the stable UI event contract.
- Re-layout on configure and scale changes. Append UI commands after world
  commands into the same render list. Keep the context-wide UI backdrop
  transparent so game scenes remain visible behind menu and pause cards.
- Keep all UI callbacks, context mutation, and rendering on the window thread.
- Add a game-requested exit path without changing immediate window-close
  behavior.

**Complete when:** a small probe game can focus, activate, and pointer-click a
button, respond to resize, and exit without a second window or event loop.

### Phase 2: Snake screen flow

**Status:** Implemented; the user confirms Start reaches the visible game
scene and Escape → Pause → Resume works. Options, Back, and Exit still need
live interaction confirmation.

- Replace the immediate-play startup with a title screen containing Start,
  Options, and Exit.
- Add a pause screen opened by Escape while playing, with Resume, Options, and
  Exit.
- Resume the exact board state and stop movement, elapsed time, and movement
  accumulation while paused.
- Let Escape/back from Options return to the screen that opened it.
- Keep game-over/restart as a separate game state and make its UI keyboard and
  pointer accessible.
- Keep directional gameplay keys separate from menu focus traversal.

**Complete when:** the entire screen flow works in the same Snake window with
keyboard and pointer input.

### Phase 3: Snake options and localization

**Status:** Implemented; compiled catalog and persisted-preference behavior
still need runtime review.

- Add a UI-selectable Arrow keys or WASD movement scheme, retaining a usable
  default if the config is absent or invalid.
- Persist options in a Snake-owned Plainroot XDG config path; use the shared
  config API instead of inventing a new file format when the installed API is
  suitable.
- Provide complete English source strings and German, Italian, Russian, Arabic,
  and Hebrew catalogs.
- Offer only languages for which the catalogs are present. Use
  `plainroot-i18n` direction APIs for LTR/RTL layout.
- The current i18n ABI selects one message locale per process. Until it gains
  safe locale-aware lookup or reinitialization, a selected language must either
  be applied after restarting Snake or limited to the next launch. The UI must
  clearly report that behavior; do not imply that labels changed live.

**Complete when:** bindings survive restart, invalid settings safely fall back,
and each complete catalog loads with correct direction.

### Phase 4: validate and generalize

- Build and stage using the games workspace `just` workflow.
- Review phone (390x844), tablet (768x1024), and laptop (1366x768) layouts.
- Check keyboard focus, pointer operation, Escape behavior, focus loss, resize,
  LTR and RTL, and screen-reader semantics exposed by `plainroot-ui`.
- Fix issues in the generic adapter rather than duplicating workarounds in
  Snake.
- Extract higher-level game-shell helpers only after Snake establishes a
  second-useful boundary for another game.

**Complete when:** results and remaining limitations are documented before
Tetris uses the adapter.

## Material 3 presentation guidance

Use the existing `plainroot-ui` semantic color, typography, spacing, shape, and
focus behavior rather than building parallel game-menu widgets. Use a clear
screen title, one primary action, secondary actions, visible keyboard focus,
and layouts that reflow to the available width. Preserve game-specific art and
keep HUD elements visually distinct from modal or full-screen navigation.

Reference: [Material 3 canonical layouts](https://m3.material.io/foundations/layout/canonical-examples/overview),
[Material 3 color roles](https://m3.material.io/styles/color/the-color-system),
and [Material 3 typography](https://m3.material.io/styles/typography/applying-type).

## Risks and open decisions

- Font fallback is currently provided by the application-facing toolkit. The
  engine needs a small private resolver or a stable shared font service before
  it can host localized `plainroot-ui` text without depending on toolkit.
- Locale changes are not live in `plainroot-i18n` ABI v1. Do not mutate global
  locale state during gameplay; prefer restart-to-apply unless the shared API
  establishes a thread-safe locale-selection contract.
- Game-specific configuration should not become desktop-global settings.
- A future toolkit integration must preserve the game's window, frame pacing,
  simulation thread, and renderer ownership.
