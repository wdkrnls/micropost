#pragma once

#include <string>

namespace micropost {

struct MpRenderOptions {
  float label_size_pt = 10.0f;   // size of btex...etex labels, in TeX points
  std::string background;        // optional #rrggbb
};

struct MpOutcome {
  bool ok = false;
  std::string data;
  std::string error;
  std::string log;
};

bool mplib_init(const std::string& res_dir, std::string& error);
void mplib_shutdown();

MpOutcome mplib_render(const std::string& source, bool ps, const MpRenderOptions& opts);

// Render one inline MetaPost fragment sharing state defined by `setup`
// (e.g. a byrne.mp main-figure setup).  Returns the inner SVG content (without
// the outer <svg> tag) and its natural size in bp, with no margin.
struct MpInlineResult {
  bool ok = false;
  std::string svg_inner;
  double width = 0.0;
  double height = 0.0;
  std::string error;
};
MpInlineResult mplib_render_inline_figure(const std::string& setup,
                                          const std::string& snippet,
                                          float label_size_pt = 10.0f);

}  // namespace micropost
