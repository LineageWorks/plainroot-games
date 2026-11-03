project(
  'plainroot-games',
  'cpp',
  version: '0.1.0',
  meson_version: '>= 1.3.0',
  default_options: [
    'warning_level=3',
    'cpp_std=c++23',
  ],
)

# This root coordinates first-class engine and game projects, each with its own
# Meson project and executable or library target.
subproject('plainroot-game-engine')
subproject('plainroot-snake')
