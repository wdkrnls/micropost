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

}  // namespace micropost
