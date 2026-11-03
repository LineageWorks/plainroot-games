#ifndef PLAINROOT_GAMES_RUNTIME_HPP
#define PLAINROOT_GAMES_RUNTIME_HPP

#include <chrono>
#include <cstdint>
#include <span>
#include <string>
#include <vector>

namespace plainroot::games {

struct Color {
  float red = 0.0F;
  float green = 0.0F;
  float blue = 0.0F;
  float alpha = 1.0F;
};

struct Rect {
  float x = 0.0F;
  float y = 0.0F;
  float width = 0.0F;
  float height = 0.0F;
};

class Canvas final {
 public:
  struct Rectangle {
    Rect bounds;
    Color color;
  };

  Canvas(uint32_t width, uint32_t height);

  uint32_t width() const noexcept { return width_; }
  uint32_t height() const noexcept { return height_; }
  void fill_rect(Rect bounds, Color color);
  std::span<const Rectangle> rectangles() const noexcept { return rectangles_; }

 private:
  friend class Runtime;

  uint32_t width_ = 0;
  uint32_t height_ = 0;
  std::vector<Rectangle> rectangles_;
};

struct KeyEvent {
  uint32_t code = 0;     // Linux evdev code
  uint32_t keysym = 0;   // XKB keysym, when available
  uint32_t modifiers = 0;
  bool pressed = false;
};

class Game {
 public:
  virtual ~Game() = default;

  // Return true when this input changes the visible game state.
  virtual bool on_key(const KeyEvent& event) = 0;

  // Called with a constant simulation step. Return true when the game view
  // changed and should be rendered again.
  virtual bool update(double fixed_seconds) = 0;

  // Draw in logical surface coordinates with a top-left origin.
  virtual void render(Canvas& canvas) const = 0;
};

struct RuntimeOptions {
  std::string title = "Plainroot Game";
  std::string app_id = "org.plainroot.Game";
  uint32_t initial_width = 960;
  uint32_t initial_height = 720;
  std::chrono::duration<double> fixed_step{1.0 / 60.0};
  Color clear_color{0.055F, 0.067F, 0.09F, 1.0F};
};

// Runs the Wayland/Vulkan host loop on the calling thread. On failure, returns
// nonzero and writes a human-readable message to error.
int run(Game& game, const RuntimeOptions& options, std::string& error);

}  // namespace plainroot::games

#endif
