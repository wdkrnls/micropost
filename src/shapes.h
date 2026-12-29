#pragma once

#include <cstdint>
#include <string>
#include <vector>

namespace micropost {

struct Segment {
  enum Cmd { MOVE, LINE, CUBIC, QUAD, CLOSE };
  Cmd cmd = MOVE;
  float c[6] = {};
};

// A paint operation in a y-up coordinate system.  A shape is a sequence of
// subpaths (MOVE starts a new one) that can be filled, stroked, or both.
struct Shape {
  std::vector<Segment> path;
  bool fill = true;
  bool stroke = false;
  // 0xAARRGGBB, as MicroTeX colours are.
  uint32_t fill_argb = 0xFF000000u;
  uint32_t stroke_argb = 0xFF000000u;
  float line_width = 1.0f;
  // Cap: 0 butt, 1 round, 2 square.  Join: 0 miter, 1 round, 2 bevel.
  int cap = 0;
  int join = 0;
  float miter_limit = 4.0f;
  std::vector<float> dash;
  float dash_offset = 0.0f;
};

struct ShapeList {
  std::vector<Shape> shapes;
};

// Append the shapes as SVG elements (no surrounding <g>).
void append_svg_shapes(std::string& out, const ShapeList& list);
// Append the shapes as PostScript painting operators (no surrounding gsave).
void append_ps_shapes(std::string& out, const ShapeList& list);

std::string svg_path_data(const std::vector<Segment>& path);
std::string ps_path_ops(const std::vector<Segment>& path);

}  // namespace micropost
