#define VK_USE_PLATFORM_WAYLAND_KHR

#include <vulkan/vulkan.h>
#include <wayland-client.h>
#include <vulkan/vulkan_wayland.h>

#include <plainroot/games/runtime.hpp>
#include <plainroot/gfx/vulkan.h>
#include <plainroot/render/commands.hpp>
#include <plainroot/wayland/wayland.h>

#include <algorithm>
#include <array>
#include <cmath>
#include <exception>
#include <string_view>
#include <unordered_set>
#include <utility>

namespace plainroot::games {
namespace {

struct Backend {
  plainroot_wayland_display* display = nullptr;
  plainroot_wayland_window* window = nullptr;
  std::string app_id;
};

int target_count(void*, size_t* count) {
  if (count == nullptr) return 0;
  *count = 1;
  return 1;
}

int get_target(void* user_data, size_t index,
               plainroot_gfx_vulkan_target_v1* target) {
  if (user_data == nullptr || index != 0 || target == nullptr ||
      target->struct_size < sizeof(*target))
    return 0;

  auto& backend = *static_cast<Backend*>(user_data);
  plainroot_wayland_window_state_v1 state{};
  state.struct_size = sizeof(state);
  if (!plainroot_wayland_window_get_state(backend.window, &state)) return 0;

  target->target_id = state.window_id;
  target->user_tag = &backend;
  target->target_name = backend.app_id.c_str();
  const float scale = state.scale > 0.0F ? state.scale : 1.0F;
  target->width = static_cast<uint32_t>(std::lround(state.width * scale));
  target->height = static_cast<uint32_t>(std::lround(state.height * scale));
  target->generation = state.generation;
  target->flags = 0;
  if ((state.flags & PLAINROOT_WAYLAND_WINDOW_CLOSE_REQUESTED) != 0)
    target->flags |= PLAINROOT_GFX_VULKAN_TARGET_CLOSED;
  if ((state.flags & PLAINROOT_WAYLAND_WINDOW_CONFIGURED) != 0 &&
      target->width != 0 && target->height != 0)
    target->flags |= PLAINROOT_GFX_VULKAN_TARGET_CONFIGURED;
  return 1;
}

int create_surface(void* user_data, VkInstance instance,
                   const plainroot_gfx_vulkan_target_v1*,
                   VkSurfaceKHR* surface) {
  if (user_data == nullptr || surface == nullptr) return 0;
  auto& backend = *static_cast<Backend*>(user_data);
  auto* display = static_cast<wl_display*>(
      plainroot_wayland_display_native_handle(backend.display));
  auto* native_surface = static_cast<wl_surface*>(
      plainroot_wayland_window_native_surface(backend.window));
  if (display == nullptr || native_surface == nullptr) return 0;

  VkWaylandSurfaceCreateInfoKHR info{};
  info.sType = VK_STRUCTURE_TYPE_WAYLAND_SURFACE_CREATE_INFO_KHR;
  info.display = display;
  info.surface = native_surface;
  return vkCreateWaylandSurfaceKHR(instance, &info, nullptr, surface) ==
         VK_SUCCESS;
}

struct Resources {
  Backend backend;
  plainroot_gfx_vulkan_renderer* renderer = nullptr;
  plainroot::render::CommandListV2 commands;

  ~Resources() {
    if (renderer != nullptr) {
      plainroot_gfx_vulkan_renderer_shutdown(renderer);
      plainroot_gfx_vulkan_renderer_destroy(renderer);
    }
    plainroot_wayland_window_destroy(backend.window);
    plainroot_wayland_display_destroy(backend.display);
  }
};

bool set_error(std::string& error, std::string_view message) {
  error.assign(message);
  return false;
}

bool update_window_state(Backend& backend,
                         plainroot_wayland_window_state_v1& state,
                         std::string& error) {
  state = {};
  state.struct_size = sizeof(state);
  if (plainroot_wayland_window_get_state(backend.window, &state)) return true;
  return set_error(error, "unable to read Wayland window state");
}

bool emit_rectangle(plainroot::render::CommandListV2& list,
                    const Canvas::Rectangle& rectangle) {
  plainroot_render_command_v2 command{};
  command.struct_size = sizeof(command);
  command.base.struct_size = sizeof(command.base);
  command.base.type = PLAINROOT_RENDER_COMMAND_RECTANGLE;
  command.base.x = rectangle.bounds.x;
  command.base.y = rectangle.bounds.y;
  command.base.width = rectangle.bounds.width;
  command.base.height = rectangle.bounds.height;
  command.base.color[0] = rectangle.color.red;
  command.base.color[1] = rectangle.color.green;
  command.base.color[2] = rectangle.color.blue;
  command.base.color[3] = rectangle.color.alpha;
  return list.emit(command);
}

bool draw(Game& game, const RuntimeOptions& options, Resources& resources,
          const plainroot_wayland_window_state_v1& state,
          bool& reconcile_pending, bool& frame_pending, bool& dirty,
          std::string& error) {
  if (reconcile_pending ||
      plainroot_gfx_vulkan_renderer_needs_recreate(resources.renderer)) {
    std::array<char, 512> message{};
    if (!plainroot_gfx_vulkan_renderer_reconcile(
            resources.renderer, message.data(), message.size()))
      return set_error(error, message.data());
    reconcile_pending =
        plainroot_gfx_vulkan_renderer_needs_recreate(resources.renderer) != 0;
    if (reconcile_pending) {
      dirty = true;
      return true;
    }
  }

  Canvas canvas(state.width, state.height);
  game.render(canvas);
  resources.commands.clear();

  plainroot_render_command_v2 clear{};
  clear.struct_size = sizeof(clear);
  clear.base.struct_size = sizeof(clear.base);
  clear.base.type = PLAINROOT_RENDER_COMMAND_CLEAR_COLOR;
  clear.base.color[0] = options.clear_color.red;
  clear.base.color[1] = options.clear_color.green;
  clear.base.color[2] = options.clear_color.blue;
  clear.base.color[3] = options.clear_color.alpha;
  if (!resources.commands.emit(clear))
    return set_error(error, "unable to emit the game background command");
  for (const auto& rectangle : canvas.rectangles()) {
    if (!emit_rectangle(resources.commands, rectangle))
      return set_error(error, "unable to emit a game rectangle command");
  }

  if (!plainroot_wayland_window_request_frame(resources.backend.window))
    return set_error(error, "unable to request a compositor-paced frame");
  frame_pending = true;

  plainroot_gfx_vulkan_frame_v2 frame{};
  frame.struct_size = sizeof(frame);
  frame.target_id = state.window_id;
  frame.target_generation = state.generation;
  frame.user_tag = &resources.backend;
  frame.scale = state.scale > 0.0F ? state.scale : 1.0F;
  frame.commands = resources.commands.native_handle();

  std::array<char, 512> message{};
  if (!plainroot_gfx_vulkan_renderer_submit_frame_v2(
          resources.renderer, &frame, message.data(), message.size()))
    return set_error(error, message.data());

  plainroot_gfx_vulkan_frame_result_v1 result{};
  result.struct_size = sizeof(result);
  if (!plainroot_gfx_vulkan_renderer_render_frame_with_result_v1(
          resources.renderer, &result, message.data(), message.size()))
    return set_error(error, message.data());

  reconcile_pending =
      (result.flags & PLAINROOT_GFX_VULKAN_FRAME_RESULT_RECREATE_REQUIRED) != 0 ||
      plainroot_gfx_vulkan_renderer_needs_recreate(resources.renderer) != 0;
  dirty = (result.flags & PLAINROOT_GFX_VULKAN_FRAME_RESULT_RETRY_REQUIRED) != 0 ||
          reconcile_pending;
  return true;
}

}  // namespace

Canvas::Canvas(uint32_t width, uint32_t height)
    : width_(width), height_(height) {
  rectangles_.reserve(256);
}

void Canvas::fill_rect(Rect bounds, Color color) {
  if (bounds.width <= 0.0F || bounds.height <= 0.0F) return;
  rectangles_.push_back({bounds, color});
}

int run(Game& game, const RuntimeOptions& options, std::string& error) {
  error.clear();
  if (options.initial_width == 0 || options.initial_height == 0 ||
      !std::isfinite(options.fixed_step.count()) ||
      options.fixed_step.count() <= 0.0) {
    error = "runtime window size and fixed step must be positive";
    return 1;
  }

  try {
    Resources resources;
    resources.backend.app_id = options.app_id;

    plainroot_wayland_display_options_v1 display_options{};
    display_options.struct_size = sizeof(display_options);
    std::array<char, 512> message{};
    if (!plainroot_wayland_display_create(&display_options,
                                          &resources.backend.display,
                                          message.data(), message.size())) {
      error = message.data();
      return 1;
    }

    plainroot_wayland_window_options_v1 window_options{};
    window_options.struct_size = sizeof(window_options);
    window_options.title = options.title.c_str();
    window_options.app_id = options.app_id.c_str();
    window_options.initial_width = options.initial_width;
    window_options.initial_height = options.initial_height;
    if (!plainroot_wayland_window_create(resources.backend.display,
                                         &window_options,
                                         &resources.backend.window,
                                         message.data(), message.size())) {
      error = message.data();
      return 1;
    }

    const std::array<const char*, 2> extensions = {
        VK_KHR_SURFACE_EXTENSION_NAME, VK_KHR_WAYLAND_SURFACE_EXTENSION_NAME};
    plainroot_gfx_vulkan_options_v1 gfx_options{};
    gfx_options.struct_size = sizeof(gfx_options);
    gfx_options.default_settings.struct_size =
        sizeof(gfx_options.default_settings);
    gfx_options.default_settings.clear_color[0] = options.clear_color.red;
    gfx_options.default_settings.clear_color[1] = options.clear_color.green;
    gfx_options.default_settings.clear_color[2] = options.clear_color.blue;
    gfx_options.default_settings.clear_color[3] = options.clear_color.alpha;
    gfx_options.instance_extensions = extensions.data();
    gfx_options.instance_extension_count = extensions.size();

    plainroot_gfx_vulkan_surface_provider_v1 provider{};
    provider.struct_size = sizeof(provider);
    provider.user_data = &resources.backend;
    provider.target_count = target_count;
    provider.get_target = get_target;
    provider.create_surface = create_surface;
    resources.renderer = plainroot_gfx_vulkan_renderer_create(
        &gfx_options, &provider, message.data(), message.size());
    if (resources.renderer == nullptr) {
      error = message.data();
      return 1;
    }
    if (!plainroot_gfx_vulkan_renderer_initialize(
            resources.renderer, message.data(), message.size())) {
      error = message.data();
      return 1;
    }
    if (!resources.commands.valid()) {
      error = "unable to allocate the game command list";
      return 1;
    }

    plainroot_wayland_window_state_v1 state{};
    if (!update_window_state(resources.backend, state, error)) return 1;

    bool running = true;
    bool configured =
        (state.flags & PLAINROOT_WAYLAND_WINDOW_CONFIGURED) != 0;
    bool dirty = configured;
    bool frame_pending = false;
    bool reconcile_pending = true;
    std::unordered_set<uint32_t> pressed_keys;
    const auto step = options.fixed_step;
    auto previous_time = std::chrono::steady_clock::now();
    std::chrono::duration<double> accumulator{0.0};

    while (running) {
      auto now = std::chrono::steady_clock::now();
      auto elapsed = now - previous_time;
      previous_time = now;
      const auto max_elapsed = std::chrono::duration<double>{0.25};
      accumulator += std::min(std::chrono::duration<double>(elapsed), max_elapsed);
      while (accumulator >= step) {
        dirty = game.update(step.count()) || dirty;
        accumulator -= step;
      }

      if (configured && dirty && !frame_pending) {
        if (!update_window_state(resources.backend, state, error)) return 1;
        if (!draw(game, options, resources, state, reconcile_pending,
                  frame_pending, dirty, error))
          return 1;
      }

      const auto remaining = std::max(std::chrono::duration<double>::zero(),
                                      step - accumulator);
      const int timeout_ms =
          static_cast<int>(std::ceil(remaining.count() * 1000.0));
      if (!plainroot_wayland_display_dispatch(resources.backend.display,
                                               timeout_ms, message.data(),
                                               message.size())) {
        error = message.data();
        return 1;
      }

      plainroot_wayland_event_v1 event{};
      event.struct_size = sizeof(event);
      while (plainroot_wayland_display_next_event(resources.backend.display,
                                                  &event)) {
        if (event.type == PLAINROOT_WAYLAND_EVENT_WINDOW_CLOSE_REQUESTED &&
            event.window_id == state.window_id) {
          running = false;
        } else if (event.type == PLAINROOT_WAYLAND_EVENT_WINDOW_CONFIGURED ||
                   event.type == PLAINROOT_WAYLAND_EVENT_WINDOW_SCALE_CHANGED) {
          if (!update_window_state(resources.backend, state, error)) return 1;
          configured =
              (state.flags & PLAINROOT_WAYLAND_WINDOW_CONFIGURED) != 0;
          dirty = configured || dirty;
          reconcile_pending = true;
        } else if (event.type == PLAINROOT_WAYLAND_EVENT_WINDOW_FRAME_READY &&
                   event.window_id == state.window_id) {
          frame_pending = false;
        } else if (event.type == PLAINROOT_WAYLAND_EVENT_KEY &&
                   event.window_id == state.window_id) {
          const bool pressed =
              (event.flags & PLAINROOT_WAYLAND_EVENT_FLAG_PRESSED) != 0;
          if (pressed)
            pressed_keys.insert(event.code);
          else
            pressed_keys.erase(event.code);
          dirty = game.on_key(
                      {event.code, event.keysym, event.modifiers, pressed}) ||
                  dirty;
        } else if (event.type == PLAINROOT_WAYLAND_EVENT_KEYBOARD_FOCUS_OUT &&
                   event.window_id == state.window_id) {
          for (const auto code : pressed_keys)
            dirty = game.on_key({code, 0, 0, false}) || dirty;
          pressed_keys.clear();
        }
        event = {};
        event.struct_size = sizeof(event);
      }
    }
  } catch (const std::exception& exception) {
    error = exception.what();
    return 1;
  } catch (...) {
    error = "unknown error in the game runtime";
    return 1;
  }
  return 0;
}

}  // namespace plainroot::games
