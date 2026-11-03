project(
  'plainroot-game-engine',
  'cpp',
  version: '0.1.0',
  meson_version: '>= 1.3.0',
  default_options: [
    'warning_level=3',
    'cpp_std=c++23',
  ],
)

wayland_dep = dependency('plainroot-wayland', version: '>= 0.5.3')
render_dep = dependency('plainroot-render', version: '>= 0.7.0')
gfx_vulkan_dep = dependency('plainroot-gfx-vulkan', version: '>= 0.4.0')
wayland_client_dep = dependency('wayland-client', version: '>= 1.22')
vulkan_dep = dependency('vulkan', version: '>= 1.2')

runtime_library = static_library(
  'plainroot-game-engine',
  'src/runtime.cpp',
  include_directories: include_directories('include'),
  dependencies: [wayland_dep, render_dep, gfx_vulkan_dep,
                 wayland_client_dep, vulkan_dep],
  install: false,
)

engine_dep = declare_dependency(
  link_with: runtime_library,
  include_directories: include_directories('include'),
  dependencies: [wayland_dep, render_dep, gfx_vulkan_dep,
                 wayland_client_dep, vulkan_dep],
)
meson.override_dependency('plainroot-game-engine', engine_dep)
