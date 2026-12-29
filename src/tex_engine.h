#pragma once

#include <string>
#include <vector>

#include "shapes.h"

namespace micropost {

struct TexRenderOptions {
  float size = 20.0f;    // px / bp at 72 dpi
  float width = 0.0f;    // wrap width, 0 = unlimited
  int mode = 0;          // 0 math, 1 mixed, 2 document
  bool display = false;
  std::string background;  // optional #rrggbb for SVG / PS
};

struct TexOutcome {
  bool ok = false;
  std::string data;
  std::string error;
  std::vector<std::string> warnings;
};

// Typeset one label for MetaPost.  Coordinates are bp, baseline at (0,0), y up.
struct Label {
  std::string tex;
  float width = 0.0f;
  float ascent = 0.0f;
  float depth = 0.0f;
  ShapeList shapes;
};

bool tex_init(const std::string& res_dir, std::string& error);
void tex_shutdown();
bool tex_available();

TexOutcome tex_render_standalone(const std::string& tex, bool ps, const TexRenderOptions& opts);

bool tex_typeset_label(const std::string& tex, float size_bp, Label& label, std::string& error);

}  // namespace micropost
