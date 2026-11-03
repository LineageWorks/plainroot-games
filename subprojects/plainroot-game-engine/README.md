# Plainroot Game Engine

This is the reusable C++ runtime project in the `plainroot-games` workspace.
It owns the Wayland/Vulkan host integration, fixed-step updates, keyboard event
delivery, and the game-facing rectangle canvas. It depends on
`plainroot-wayland`, `plainroot-render`, and `plainroot-gfx-vulkan` from the
`plainroot-desktop` workspace.

The engine is currently composed into the root workspace build. Its API is
still being shaped by the first-class games that consume it; it is not yet an
installed or version-stable library.
