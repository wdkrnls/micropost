#include "mplib_engine.h"

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>

#ifdef _WIN32
#include <io.h>
#define access _access
#define R_OK 4
#else
#include <unistd.h>
#endif

#include "shapes.h"
#include "tex_engine.h"

extern "C" {
#include <w2c/config.h>
#include "mplib.h"
#include "mplibps.h"
}

// Accessors for exported paths; mplib keeps these macros private to its
// backend sources.
#define gr_next_knot(A) ((A)->next)
#define gr_x_coord(A) ((A)->x_coord)
#define gr_y_coord(A) ((A)->y_coord)
#define gr_left_x(A) ((A)->left_x)
#define gr_left_y(A) ((A)->left_y)
#define gr_right_x(A) ((A)->right_x)
#define gr_right_y(A) ((A)->right_y)
#define gr_right_type(A) ((A)->data.types.right_type)
#define gr_left_type(A) ((A)->data.types.left_type)

namespace micropost {

extern std::string g_resource_dir;

namespace {

struct Rgb {
  double r = 0, g = 0, b = 0;
};

Rgb rgb_from_model(int model, double a, double b, double c, double d) {
  Rgb out;
  switch (model) {
    case mp_no_model:
      return {0, 0, 0};
    case mp_grey_model:
      out.r = out.g = out.b = a;
      return out;
    case mp_cmyk_model: {
      const double cc = a, mm = b, yy = c, kk = d;
      out.r = 1.0 - std::min(1.0, cc + kk);
      out.g = 1.0 - std::min(1.0, mm + kk);
      out.b = 1.0 - std::min(1.0, yy + kk);
      return out;
    }
    case mp_rgb_model:
      return {a, b, c};
    default:
      return {0, 0, 0};
  }
}

uint32_t argb_of(const Rgb& c) {
  const auto ch = [](double v) {
    v = v < 0 ? 0 : v > 1 ? 1 : v;
    return static_cast<uint32_t>(std::lround(v * 255.0));
  };
  return 0xFF000000u | (ch(c.r) << 16) | (ch(c.g) << 8) | ch(c.b);
}

// A fill/draw can carry `withprescript "MICROPOST-ALPHA:<a>"` to request
// transparency (used by the adapted mp-geom2d pseudo-transparency helper).
uint32_t apply_alpha_prescript(const char* pre, uint32_t argb) {
  static const char* kAlphaPrefix = "MICROPOST-ALPHA:";
  const size_t n = std::strlen(kAlphaPrefix);
  if (pre == nullptr || std::strncmp(pre, kAlphaPrefix, n) != 0) return argb;
  double a = std::atof(pre + n);
  if (a < 0) a = 0;
  if (a > 1) a = 1;
  const uint32_t alpha = static_cast<uint32_t>(std::lround(a * 255.0));
  return (argb & 0x00FFFFFFu) | (alpha << 24);
}

struct PenInfo {
  double tx = 0, ty = 0;
  double sx = 1, rx = 0, ry = 0, sy = 1;
  double ww = 1;
  bool elliptical = false;
};

double coord_range_x(mp_gr_knot h, double dz) {
  double zlo = 0, zhi = 0;
  mp_gr_knot f = h;
  while (h != nullptr) {
    const double vals[3] = {gr_x_coord(h), gr_right_x(h), gr_left_x(h)};
    for (double z : vals) {
      if (z < zlo) zlo = z;
      else if (z > zhi) zhi = z;
    }
    h = gr_next_knot(h);
    if (h == f) break;
  }
  return (zhi - zlo <= dz ? 10.0 / 65536.0 : 1.0);
}

double coord_range_y(mp_gr_knot h, double dz) {
  double zlo = 0, zhi = 0;
  mp_gr_knot f = h;
  while (h != nullptr) {
    const double vals[3] = {gr_y_coord(h), gr_right_y(h), gr_left_y(h)};
    for (double z : vals) {
      if (z < zlo) zlo = z;
      else if (z > zhi) zhi = z;
    }
    h = gr_next_knot(h);
    if (h == f) break;
  }
  return (zhi - zlo <= dz ? 10.0 / 65536.0 : 1.0);
}

// Characteristics of an elliptical MetaPost pen, in MetaPost's y-up space.
// This mirrors mp_svg_pen_info() in mplib's svgout.w, without its SVG flip.
PenInfo pen_info(mp_gr_knot path, mp_gr_knot pen) {
  PenInfo pi;
  if (pen == nullptr) return pi;
  if (gr_next_knot(pen) != pen) return pi;  // only single-knot (elliptical) pens
  pi.elliptical = true;

  double wx, wy;
  if (gr_right_x(pen) == gr_x_coord(pen) && gr_left_y(pen) == gr_y_coord(pen)) {
    wx = std::fabs(gr_left_x(pen) - gr_x_coord(pen));
    wy = std::fabs(gr_right_y(pen) - gr_y_coord(pen));
  } else {
    double a = gr_left_x(pen) - gr_x_coord(pen);
    double b = gr_right_x(pen) - gr_x_coord(pen);
    wx = std::sqrt(a * a + b * b);
    a = gr_left_y(pen) - gr_y_coord(pen);
    b = gr_right_y(pen) - gr_y_coord(pen);
    wy = std::sqrt(a * a + b * b);
  }
  if ((wy / coord_range_x(path, wx)) >= (wx / coord_range_y(path, wy)))
    pi.ww = wy;
  else
    pi.ww = wx;

  pi.tx = gr_x_coord(pen);
  pi.ty = gr_y_coord(pen);
  pi.sx = gr_left_x(pen) - pi.tx;
  pi.rx = gr_left_y(pen) - pi.ty;
  pi.ry = gr_right_x(pen) - pi.tx;
  pi.sy = gr_right_y(pen) - pi.ty;
  if (pi.ww != 1.0) {
    if (pi.ww == 0) {
      pi.sx = 1;
      pi.sy = 1;
      pi.rx = 0;
      pi.ry = 0;
    } else {
      pi.sx /= pi.ww;
      pi.sy /= pi.ww;
      pi.rx /= pi.ww;
      pi.ry /= pi.ww;
    }
  }
  return pi;
}

bool pen_is_identity(const PenInfo& p) {
  return p.sx == 1 && p.sy == 1 && p.rx == 0 && p.ry == 0 && p.tx == 0 && p.ty == 0;
}

void invert_pen_point(const PenInfo& p, double& x, double& y) {
  const double det = p.sx * p.sy - p.rx * p.ry;
  if (std::fabs(det) < 1e-12) return;
  const double dx = x - p.tx;
  const double dy = y - p.ty;
  x = (p.sy * dx - p.ry * dy) / det;
  y = (-p.rx * dx + p.sx * dy) / det;
}

bool mp_is_curved(mp_gr_knot p, mp_gr_knot q) {
  constexpr double bend_tolerance = 131.0 / 65536.0;
  if (gr_right_x(p) == gr_x_coord(p) && gr_right_y(p) == gr_y_coord(p) &&
      gr_left_x(q) == gr_x_coord(q) && gr_left_y(q) == gr_y_coord(q))
    return false;
  double d = gr_left_x(q) - gr_right_x(p);
  if (std::fabs(gr_right_x(p) - gr_x_coord(p) - d) <= bend_tolerance &&
      std::fabs(gr_x_coord(q) - gr_left_x(q) - d) <= bend_tolerance) {
    d = gr_left_y(q) - gr_right_y(p);
    if (std::fabs(gr_right_y(p) - gr_y_coord(p) - d) <= bend_tolerance &&
        std::fabs(gr_y_coord(q) - gr_left_y(q) - d) <= bend_tolerance)
      return false;
  }
  return true;
}

using MapPoint = void (*)(const PenInfo*, double&, double&);

void map_identity(const PenInfo*, double&, double&) {}
void map_inverse(const PenInfo* p, double& x, double& y) { invert_pen_point(*p, x, y); }

// Convert an exported MetaPost path to segments, optionally pre-transforming
// every point by the inverse of the pen's matrix.
std::vector<Segment> mp_path_segments(mp_gr_knot h, const PenInfo* pen) {
  std::vector<Segment> out;
  if (h == nullptr) return out;
  const MapPoint map = (pen != nullptr && !pen_is_identity(*pen)) ? map_inverse : map_identity;

  auto pt = [&](double x, double y, float& ox, float& oy) {
    map(pen, x, y);
    ox = static_cast<float>(x);
    oy = static_cast<float>(y);
  };

  float x0, y0;
  pt(gr_x_coord(h), gr_y_coord(h), x0, y0);
  {
    Segment s;
    s.cmd = Segment::MOVE;
    s.c[0] = x0; s.c[1] = y0;
    out.push_back(s);
  }

  mp_gr_knot p = h;
  for (;;) {
    if (gr_right_type(p) == mp_endpoint) {
      if (p == h) {
        // A degenerate path is drawn as a dot (as in MetaPost's backends).
        Segment s;
        s.cmd = Segment::LINE;
        double dx = gr_x_coord(p) + 0.001, dy = gr_y_coord(p);
        pt(dx, dy, s.c[0], s.c[1]);
        out.push_back(s);
      }
      break;
    }
    mp_gr_knot q = gr_next_knot(p);
    if (mp_is_curved(p, q)) {
      Segment s;
      s.cmd = Segment::CUBIC;
      double x, y;
      x = gr_right_x(p); y = gr_right_y(p); pt(x, y, s.c[0], s.c[1]);
      x = gr_left_x(q);  y = gr_left_y(q);  pt(x, y, s.c[2], s.c[3]);
      x = gr_x_coord(q); y = gr_y_coord(q); pt(x, y, s.c[4], s.c[5]);
      out.push_back(s);
    } else if (q != h) {
      Segment s;
      s.cmd = Segment::LINE;
      double x = gr_x_coord(q), y = gr_y_coord(q);
      pt(x, y, s.c[0], s.c[1]);
      out.push_back(s);
    }
    p = q;
    if (p == h) {
      Segment s;
      s.cmd = Segment::CLOSE;
      out.push_back(s);
      break;
    }
  }
  return out;
}

std::string fmt_matrix_svg(const PenInfo& p) {
  char buf[256];
  std::snprintf(buf, sizeof(buf), "matrix(%.6f,%.6f,%.6f,%.6f,%.6f,%.6f)",
                p.sx, p.rx, p.ry, p.sy, p.tx, p.ty);
  return buf;
}

std::string fmt_matrix_ps(const PenInfo& p) {
  char buf[256];
  std::snprintf(buf, sizeof(buf), "[%.6f %.6f %.6f %.6f %.6f %.6f] concat",
                p.sx, p.rx, p.ry, p.sy, p.tx, p.ty);
  return buf;
}

// ---- the label table used while a MetaPost run is being exported ---------

const char* kLabelPrefix = "MICROPOST-LABEL:";

bool label_id_from_prescript(const char* pre, int& id) {
  if (pre == nullptr) return false;
  const size_t n = std::strlen(kLabelPrefix);
  if (std::strncmp(pre, kLabelPrefix, n) != 0) return false;
  id = std::atoi(pre + n);
  return true;
}

// Recover the affine transform of a label's placeholder polygon.
// Local placeholder coordinates: p0=(0,ascent), p1=(w,ascent),
// p2=(w,-depth), p3=(0,-depth), p4=inset near p0.
bool label_transform(mp_gr_knot h, const Label& label, PenInfo& out) {
  std::vector<std::pair<double, double>> pts;
  if (h == nullptr) return false;
  mp_gr_knot p = h;
  do {
    pts.push_back({gr_x_coord(p), gr_y_coord(p)});
    p = gr_next_knot(p);
  } while (p != h);
  if (pts.size() != 5) return false;
  int short_edge = 0;
  double best = 1e300;
  for (int i = 0; i < 5; i++) {
    const auto& a = pts[static_cast<size_t>(i)];
    const auto& b = pts[static_cast<size_t>((i + 1) % 5)];
    const double dx = a.first - b.first, dy = a.second - b.second;
    const double d2 = dx * dx + dy * dy;
    if (d2 < best) { best = d2; short_edge = i; }
  }
  // short_edge is p4->p0, so p0 is the next point in cyclic order.
  const auto p0 = pts[static_cast<size_t>((short_edge + 1) % 5)];
  const auto p1 = pts[static_cast<size_t>((short_edge + 2) % 5)];
  const auto p3 = pts[static_cast<size_t>((short_edge + 4) % 5)];
  const double w = label.width;
  const double total_h = label.ascent + label.depth;
  if (w <= 1e-9 || total_h <= 1e-9) return false;
  const double ax = (p1.first - p0.first) / w;
  const double ay = (p1.second - p0.second) / w;
  const double cx = (p3.first - p0.first) / (-total_h);
  const double cy = (p3.second - p0.second) / (-total_h);
  out.sx = ax; out.rx = ay; out.ry = cx; out.sy = cy;
  // p0 is the local point (0, ascent); the label's shapes have their origin
  // on the baseline, so shift the translation down by the ascent.
  out.tx = p0.first - cx * label.ascent;
  out.ty = p0.second - cy * label.ascent;
  out.ww = 1;
  out.elliptical = false;
  return true;
}

// ---- SVG export of one MetaPost edge structure ---------------------------

struct ClipId {
  int value = 0;
};

bool rgb_is_black(const Rgb& c) {
  return c.r < 1e-6 && c.g < 1e-6 && c.b < 1e-6;
}

// MetaPost's `draw <picture> withcolor c` recolours every object of the
// picture.  Labels arrive as placeholder fills carrying the MicroTeX shapes;
// if MetaPost assigned a non-black colour to the placeholder, apply it to the
// label shapes too (coordinates, white player names, red atom annotations...).
ShapeList recolored_shapes(const ShapeList& in, uint32_t argb) {
  ShapeList out = in;
  for (auto& s : out.shapes) {
    s.fill_argb = argb;
    s.stroke_argb = argb;
  }
  return out;
}

void emit_label_svg(std::string& out, const Label& label, const PenInfo& m,
                    bool override_color, uint32_t color) {
  char buf[256];
  std::snprintf(buf, sizeof(buf), "<g transform=\"matrix(%.6f,%.6f,%.6f,%.6f,%.6f,%.6f)\">\n",
                m.sx, m.rx, m.ry, m.sy, m.tx, m.ty);
  out += buf;
  if (override_color) {
    const ShapeList shapes = recolored_shapes(label.shapes, color);
    append_svg_shapes(out, shapes);
  } else {
    append_svg_shapes(out, label.shapes);
  }
  out += "</g>\n";
}

void emit_label_ps(std::string& out, const Label& label, const PenInfo& m,
                   bool override_color, uint32_t color) {
  char buf[256];
  std::snprintf(buf, sizeof(buf), "gsave\n[%.6f %.6f %.6f %.6f %.6f %.6f] concat\n",
                m.sx, m.rx, m.ry, m.sy, m.tx, m.ty);
  out += buf;
  if (override_color) {
    const ShapeList shapes = recolored_shapes(label.shapes, color);
    append_ps_shapes(out, shapes);
  } else {
    append_ps_shapes(out, label.shapes);
  }
  out += "grestore\n";
}

void mp_edge_svg(std::string& out, const mp_edge_object* edge,
                 const std::vector<Label>& labels, ClipId& clip) {
  for (mp_graphic_object* p = edge->body; p != nullptr; p = p->next) {
    switch (p->type) {
      case mp_fill_code: {
        auto* f = reinterpret_cast<mp_fill_object*>(p);
        const Rgb col = rgb_from_model(f->color_model, f->color.a_val, f->color.b_val,
                                       f->color.c_val, f->color.d_val);
        const uint32_t argb = apply_alpha_prescript(f->pre_script, argb_of(col));
        int id;
        if (label_id_from_prescript(f->pre_script, id) &&
            id >= 0 && static_cast<size_t>(id) < labels.size()) {
          PenInfo m;
          if (label_transform(f->path_p, labels[static_cast<size_t>(id)], m)) {
            emit_label_svg(out, labels[static_cast<size_t>(id)], m,
                           !rgb_is_black(col), argb);
            break;
          }
        }
        if (f->pen_p == nullptr) {
          Shape s;
          s.path = mp_path_segments(f->path_p, nullptr);
          s.fill = true; s.stroke = false;
          s.fill_argb = argb;
          ShapeList list; list.shapes.push_back(std::move(s));
          append_svg_shapes(out, list);
          if (f->htap_p != nullptr) {
            Shape h;
            h.path = mp_path_segments(f->htap_p, nullptr);
            h.fill = true; h.stroke = false;
            h.fill_argb = argb;
            ShapeList hl; hl.shapes.push_back(std::move(h));
            append_svg_shapes(out, hl);
          }
        } else {
          PenInfo pi = pen_info(f->path_p, f->pen_p);
          if (pi.elliptical) {
            if (!pen_is_identity(pi)) {
              out += "<g transform=\"" + fmt_matrix_svg(pi) + "\">\n";
            }
            Shape s;
            s.path = mp_path_segments(f->path_p, &pi);
            s.fill = true; s.stroke = true;
            s.fill_argb = s.stroke_argb = argb;
            s.line_width = static_cast<float>(pi.ww);
            s.cap = 1;
            s.join = f->ljoin == 1 ? 1 : f->ljoin == 2 ? 2 : 0;
            s.miter_limit = static_cast<float>(f->miterlim);
            ShapeList list; list.shapes.push_back(std::move(s));
            append_svg_shapes(out, list);
            if (!pen_is_identity(pi)) out += "</g>\n";
          } else {
            Shape s;
            s.path = mp_path_segments(f->path_p, nullptr);
            s.fill = true; s.stroke = false;
            s.fill_argb = argb;
            ShapeList list; list.shapes.push_back(std::move(s));
            append_svg_shapes(out, list);
          }
        }
      } break;
      case mp_stroked_code: {
        auto* f = reinterpret_cast<mp_stroked_object*>(p);
        const Rgb col = rgb_from_model(f->color_model, f->color.a_val, f->color.b_val,
                                       f->color.c_val, f->color.d_val);
        const uint32_t argb = apply_alpha_prescript(f->pre_script, argb_of(col));
        PenInfo pi = pen_info(f->path_p, f->pen_p);
        if (pi.elliptical) {
          if (!pen_is_identity(pi)) {
            out += "<g transform=\"" + fmt_matrix_svg(pi) + "\">\n";
          }
          Shape s;
          s.path = mp_path_segments(f->path_p, &pi);
          s.fill = false; s.stroke = true;
          s.stroke_argb = argb;
          s.line_width = static_cast<float>(pi.ww);
          s.cap = f->lcap;
          s.join = f->ljoin;
          s.miter_limit = static_cast<float>(f->miterlim);
          if (f->dash_p != nullptr && f->dash_p->array != nullptr) {
            for (double* d = f->dash_p->array; *d >= 0; ++d)
              s.dash.push_back(static_cast<float>(*d));
            s.dash_offset = static_cast<float>(f->dash_p->offset);
          }
          ShapeList list; list.shapes.push_back(std::move(s));
          append_svg_shapes(out, list);
          if (!pen_is_identity(pi)) out += "</g>\n";
        } else {
          Shape s;
          s.path = mp_path_segments(f->path_p, nullptr);
          s.fill = true; s.stroke = false;
          s.fill_argb = argb;
          ShapeList list; list.shapes.push_back(std::move(s));
          append_svg_shapes(out, list);
        }
      } break;
      case mp_start_clip_code: {
        auto* c = reinterpret_cast<mp_clip_object*>(p);
        clip.value++;
        char buf[128];
        std::snprintf(buf, sizeof(buf), "<defs><clipPath id=\"mpclip%d\"><path d=\"", clip.value);
        out += buf;
        out += svg_path_data(mp_path_segments(c->path_p, nullptr));
        out += "\"/></clipPath></defs>\n";
        std::snprintf(buf, sizeof(buf), "<g clip-path=\"url(#mpclip%d)\">\n", clip.value);
        out += buf;
      } break;
      case mp_stop_clip_code:
        out += "</g>\n";
        break;
      case mp_start_bounds_code:
      case mp_stop_bounds_code:
      case mp_special_code:
        break;
      case mp_text_code:
        // Plain MetaPost strings (label "text") use TFM fonts and the engine's
        // own text nodes; MicroPost expects typeset text through btex...etex.
        break;
      default:
        break;
    }
  }
}

void mp_edge_ps(std::string& out, const mp_edge_object* edge,
                const std::vector<Label>& labels) {
  for (mp_graphic_object* p = edge->body; p != nullptr; p = p->next) {
    switch (p->type) {
      case mp_fill_code: {
        auto* f = reinterpret_cast<mp_fill_object*>(p);
        const Rgb col = rgb_from_model(f->color_model, f->color.a_val, f->color.b_val,
                                       f->color.c_val, f->color.d_val);
        const uint32_t argb = apply_alpha_prescript(f->pre_script, argb_of(col));
        int id;
        if (label_id_from_prescript(f->pre_script, id) &&
            id >= 0 && static_cast<size_t>(id) < labels.size()) {
          PenInfo m;
          if (label_transform(f->path_p, labels[static_cast<size_t>(id)], m)) {
            emit_label_ps(out, labels[static_cast<size_t>(id)], m,
                          !rgb_is_black(col), argb);
            break;
          }
        }
        if (f->pen_p == nullptr) {
          Shape s;
          s.path = mp_path_segments(f->path_p, nullptr);
          s.fill = true; s.stroke = false;
          s.fill_argb = argb;
          ShapeList list; list.shapes.push_back(std::move(s));
          append_ps_shapes(out, list);
          if (f->htap_p != nullptr) {
            Shape h;
            h.path = mp_path_segments(f->htap_p, nullptr);
            h.fill = true; h.stroke = false;
            h.fill_argb = argb;
            ShapeList hl; hl.shapes.push_back(std::move(h));
            append_ps_shapes(out, hl);
          }
        } else {
          PenInfo pi = pen_info(f->path_p, f->pen_p);
          if (pi.elliptical) {
            if (!pen_is_identity(pi)) {
              out += "gsave\n";
              out += fmt_matrix_ps(pi);
              out += "\n";
            }
            Shape s;
            s.path = mp_path_segments(f->path_p, &pi);
            s.fill = true; s.stroke = true;
            s.fill_argb = s.stroke_argb = argb;
            s.line_width = static_cast<float>(pi.ww);
            s.cap = 1;
            s.join = f->ljoin == 1 ? 1 : f->ljoin == 2 ? 2 : 0;
            s.miter_limit = static_cast<float>(f->miterlim);
            ShapeList list; list.shapes.push_back(std::move(s));
            append_ps_shapes(out, list);
            if (!pen_is_identity(pi)) out += "grestore\n";
          } else {
            Shape s;
            s.path = mp_path_segments(f->path_p, nullptr);
            s.fill = true; s.stroke = false;
            s.fill_argb = argb;
            ShapeList list; list.shapes.push_back(std::move(s));
            append_ps_shapes(out, list);
          }
        }
      } break;
      case mp_stroked_code: {
        auto* f = reinterpret_cast<mp_stroked_object*>(p);
        const Rgb col = rgb_from_model(f->color_model, f->color.a_val, f->color.b_val,
                                       f->color.c_val, f->color.d_val);
        const uint32_t argb = apply_alpha_prescript(f->pre_script, argb_of(col));
        PenInfo pi = pen_info(f->path_p, f->pen_p);
        if (pi.elliptical) {
          if (!pen_is_identity(pi)) {
            out += "gsave\n";
            out += fmt_matrix_ps(pi);
            out += "\n";
          }
          Shape s;
          s.path = mp_path_segments(f->path_p, &pi);
          s.fill = false; s.stroke = true;
          s.stroke_argb = argb;
          s.line_width = static_cast<float>(pi.ww);
          s.cap = f->lcap;
          s.join = f->ljoin;
          s.miter_limit = static_cast<float>(f->miterlim);
          if (f->dash_p != nullptr && f->dash_p->array != nullptr) {
            for (double* d = f->dash_p->array; *d >= 0; ++d)
              s.dash.push_back(static_cast<float>(*d));
            s.dash_offset = static_cast<float>(f->dash_p->offset);
          }
          ShapeList list; list.shapes.push_back(std::move(s));
          append_ps_shapes(out, list);
          if (!pen_is_identity(pi)) out += "grestore\n";
        } else {
          Shape s;
          s.path = mp_path_segments(f->path_p, nullptr);
          s.fill = true; s.stroke = false;
          s.fill_argb = argb;
          ShapeList list; list.shapes.push_back(std::move(s));
          append_ps_shapes(out, list);
        }
      } break;
      case mp_start_clip_code: {
        auto* c = reinterpret_cast<mp_clip_object*>(p);
        out += "gsave\nnewpath\n";
        out += ps_path_ops(mp_path_segments(c->path_p, nullptr));
        out += "clip\nnewpath\n";
      } break;
      case mp_stop_clip_code:
        out += "grestore\n";
        break;
      case mp_start_bounds_code:
      case mp_stop_bounds_code:
      case mp_special_code:
      case mp_text_code:
      default:
        break;
    }
  }
}

double edge_width(const mp_edge_object* e) {
  return e->minx > e->maxx ? 0.0 : e->maxx - e->minx;
}
double edge_height(const mp_edge_object* e) {
  return e->miny > e->maxy ? 0.0 : e->maxy - e->miny;
}

// ---- rendering all pages of a run -----------------------------------------

std::string export_svg(const std::vector<mp_edge_object*>& edges,
                       const std::vector<Label>& labels, const std::string& background,
                       double margin, double* out_width = nullptr, double* out_height = nullptr) {
  const double gap = 8.0;
  double max_w = 0.0, total_h = 0.0;
  for (size_t i = 0; i < edges.size(); i++) {
    const double w = edge_width(edges[i]) + 2 * margin;
    const double h = edge_height(edges[i]) + 2 * margin;
    max_w = std::max(max_w, w);
    total_h += h;
    if (i + 1 < edges.size()) total_h += gap;
  }
  if (max_w <= 0) max_w = 1;
  if (total_h <= 0) total_h = 1;

  std::string out;
  char buf[256];
  std::snprintf(buf, sizeof(buf),
                "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%.3f\" height=\"%.3f\" "
                "viewBox=\"0 0 %.3f %.3f\">\n",
                max_w, total_h, max_w, total_h);
  out += buf;
  if (!background.empty()) {
    std::snprintf(buf, sizeof(buf),
                  "<rect x=\"0\" y=\"0\" width=\"%.3f\" height=\"%.3f\" fill=\"%s\"/>\n",
                  max_w, total_h, background.c_str());
    out += buf;
  }
  double y_cursor = 0.0;
  ClipId clip;
  for (const auto* e : edges) {
    const double w = edge_width(e) + 2 * margin;
    const double h = edge_height(e) + 2 * margin;
    if (e->minx > e->maxx || e->miny > e->maxy) { y_cursor += h + gap; continue; }
    const double tx = -e->minx + margin + (max_w - w) * 0.5;
    const double ty = y_cursor + e->maxy + margin;
    std::snprintf(buf, sizeof(buf), "<g transform=\"translate(%.4f,%.4f) scale(1,-1)\">\n", tx, ty);
    out += buf;
    mp_edge_svg(out, e, labels, clip);
    out += "</g>\n";
    y_cursor += h + gap;
  }
  out += "</svg>\n";
  if (out_width != nullptr) *out_width = max_w;
  if (out_height != nullptr) *out_height = total_h;
  return out;
}

std::string export_ps(const std::vector<mp_edge_object*>& edges,
                      const std::vector<Label>& labels, const std::string& background) {
  const double margin = 1.0;
  double max_w = 0.0, max_h = 0.0;
  for (const auto* e : edges) {
    max_w = std::max(max_w, edge_width(e) + 2 * margin);
    max_h = std::max(max_h, edge_height(e) + 2 * margin);
  }
  if (max_w <= 0) max_w = 1;
  if (max_h <= 0) max_h = 1;
  const bool single = edges.size() == 1;
  char buf[256];
  std::string out = single ? "%!PS-Adobe-3.0 EPSF-3.0\n" : "%!PS-Adobe-3.0\n";
  out += "%%Creator: MicroPost\n";
  if (!single) {
    std::snprintf(buf, sizeof(buf), "%%%%Pages: %zu\n", edges.size());
    out += buf;
  }
  std::snprintf(buf, sizeof(buf), "%%%%BoundingBox: 0 0 %d %d\n",
                static_cast<int>(std::ceil(max_w)), static_cast<int>(std::ceil(max_h)));
  out += buf;
  out += "%%EndComments\n";
  unsigned bgv = 0;
  const bool have_bg = background.size() == 7 && background[0] == '#' &&
                       std::sscanf(background.c_str() + 1, "%06x", &bgv) == 1;
  for (size_t i = 0; i < edges.size(); i++) {
    const auto* e = edges[i];
    if (!single) {
      std::snprintf(buf, sizeof(buf), "%%%%Page: %zu %zu\n", i + 1, i + 1);
      out += buf;
    }
    out += "gsave\n";
    if (have_bg) {
      std::snprintf(buf, sizeof(buf),
                    "%.4f %.4f %.4f setrgbcolor 0 0 %.4f %.4f rectfill\n",
                    ((bgv >> 16) & 0xFF) / 255.0, ((bgv >> 8) & 0xFF) / 255.0,
                    (bgv & 0xFF) / 255.0, max_w, max_h);
      out += buf;
    }
    if (e->minx <= e->maxx && e->miny <= e->maxy) {
      std::snprintf(buf, sizeof(buf), "%.4f %.4f translate\n", margin - e->minx, margin - e->miny);
      out += buf;
      mp_edge_ps(out, e, labels);
    }
    out += "grestore\nshowpage\n";
  }
  out += "%%EOF\n";
  return out;
}

// ---- mplib callbacks ------------------------------------------------------

struct MpContext {
  std::string res_dir;
  float label_size_bp = 10.0f * 72.0f / 72.27f;
  std::vector<Label> labels;
};

char* find_file_cb(MP mp, const char* fname, const char* fmode, int ftype) {
  (void)ftype;
  if (fname == nullptr) return nullptr;
  if (fmode != nullptr && fmode[0] != 'r') return nullptr;
  if (access(fname, R_OK) == 0) {
    char* r = static_cast<char*>(std::malloc(std::strlen(fname) + 1));
    std::strcpy(r, fname);
    return r;
  }
  auto* ctx = static_cast<MpContext*>(mp_userdata(mp));
  if (ctx != nullptr) {
    const std::string candidates[] = {
        ctx->res_dir + "/metapost/" + fname,
        ctx->res_dir + "/" + fname,
    };
    for (const auto& c : candidates) {
      if (access(c.c_str(), R_OK) == 0) {
        char* r = static_cast<char*>(std::malloc(c.size() + 1));
        std::strcpy(r, c.c_str());
        return r;
      }
    }
  }
  return nullptr;
}

std::string trim(const std::string& s) {
  size_t a = 0, b = s.size();
  while (a < b && (s[a] == ' ' || s[a] == '\t' || s[a] == '\n' || s[a] == '\r')) ++a;
  while (b > a && (s[b - 1] == ' ' || s[b - 1] == '\t' || s[b - 1] == '\n' || s[b - 1] == '\r')) --b;
  return s.substr(a, b - a);
}

char* make_text_cb(MP mp, const char* str, size_t len, int mode) {
  auto* ctx = static_cast<MpContext*>(mp_userdata(mp));
  auto dup = [](const std::string& s) {
    char* r = static_cast<char*>(std::malloc(s.size() + 1));
    std::memcpy(r, s.c_str(), s.size() + 1);
    return r;
  };
  if (ctx == nullptr) return dup("");
  if (mode == 1) {
    // verbatimtex...etex is a TeX preamble in classic MetaPost; MicroTeX
    // needs no preamble.  Returning NULL tells mplib not to inject a script.
    return nullptr;
  }
  std::string tex = trim(std::string(str, len));
  // textext()/TEX() in micropost.mp prefix their argument with this marker to
  // ask for MicroTeX's mixed prose+math mode instead of pure math mode.
  static const char* kMixedPrefix = "%%micropost-mixed%%";
  const size_t prefix_len = std::strlen(kMixedPrefix);
  int input_mode = 0;
  if (tex.compare(0, prefix_len, kMixedPrefix) == 0) {
    input_mode = 1;
    tex = trim(tex.substr(prefix_len));
  }
  if (tex.empty()) return dup("nullpicture");
  Label label;
  std::string err;
  if (!tex_typeset_label(tex, ctx->label_size_bp, input_mode, label, err)) {
    std::fprintf(stderr, "micropost: label typesetting failed: %s\n", err.c_str());
    return dup("nullpicture");
  }
  if (label.width <= 0.0f || label.ascent + label.depth <= 0.0f) {
    return dup("nullpicture");
  }
  const int id = static_cast<int>(ctx->labels.size());
  ctx->labels.push_back(label);
  const Label& L = ctx->labels.back();
  const double w = L.width;
  const double top = L.ascent;
  const double depth = L.depth;
  const double total_h = top + depth;
  const double ex = std::max(1e-4, w * 0.001);
  const double ey = std::max(1e-4, total_h * 0.001);
  char buf[1024];
  std::snprintf(buf, sizeof(buf),
                "image(fill (0,%.6f)--(%.6f,%.6f)--(%.6f,%.6f)--(0,%.6f)--(%.6f,%.6f)--cycle "
                "withcolor (0,0,0) withprescript \"MICROPOST-LABEL:%d\")",
                top, w, top, w, -depth, -depth, ex, top - ey, id);
  return dup(buf);
}

}  // namespace

bool mplib_init(const std::string& res_dir, std::string& error) {
  if (access((res_dir + "/metapost/plain.mp").c_str(), R_OK) != 0) {
    error = "MetaPost plain.mp not found under " + res_dir + "/metapost";
    return false;
  }
  return true;
}

void mplib_shutdown() {}

namespace {


// Remove top-level verbatimtex...etex blocks.  MicroPost has no TeX
// preamble (MicroTeX's packages are built in), and mplib's non-interactive
// preprocessing of verbatimtex can disturb the input state for the next btex.
std::string strip_verbatimtex(const std::string& src) {
  std::string out;
  out.reserve(src.size());
  size_t i = 0;
  const size_t n = src.size();
  bool in_string = false;
  bool in_comment = false;
  auto is_letter = [](char c) {
    return (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z');
  };
  while (i < n) {
    const char c = src[i];
    if (in_comment) {
      out.push_back(c);
      i++;
      if (c == '\n') in_comment = false;
      continue;
    }
    if (in_string) {
      out.push_back(c);
      i++;
      if (c == '"') in_string = false;
      continue;
    }
    if (c == '%') {
      in_comment = true;
      out.push_back(c);
      i++;
      continue;
    }
    if (c == '"') {
      in_string = true;
      out.push_back(c);
      i++;
      continue;
    }
    const bool word_start = (i == 0 || !is_letter(src[i - 1]));
    if (word_start && src.compare(i, 11, "verbatimtex") == 0 &&
        (i + 11 >= n || !is_letter(src[i + 11]))) {
      size_t j = i + 11;
      while (j < n) {
        const bool prev_ws = (j == 0 || src[j - 1] == ' ' || src[j - 1] == '\t' ||
                              src[j - 1] == '\n' || src[j - 1] == '\r');
        if (prev_ws && src.compare(j, 4, "etex") == 0 &&
            (j + 4 >= n || !is_letter(src[j + 4]))) {
          j += 4;
          break;
        }
        j++;
      }
      // Preserve newlines so any line-oriented diagnostics stay in step.
      for (size_t k = i; k < j; k++) {
        if (src[k] == '\n') out.push_back('\n');
      }
      out.push_back(' ');
      i = j;
      continue;
    }
    out.push_back(c);
    i++;
  }
  return out;
}

MpOutcome run_mp_render(const std::string& source, bool ps, const MpRenderOptions& opts,
                        double margin, double* out_w, double* out_h) {
  MpOutcome out;
  MpContext ctx;
  ctx.res_dir = g_resource_dir;
  if (opts.label_size_pt > 0) ctx.label_size_bp = opts.label_size_pt * 72.0f / 72.27f;

  MP_options* opt = mp_options();
  if (opt == nullptr) {
    out.error = "mp_options() failed";
    return out;
  }
  opt->noninteractive = 1;
  opt->extensions = 1;
  opt->ini_version = 0;
  opt->halt_on_error = 1;
  opt->mem_name = const_cast<char*>("plain");
  opt->math_mode = mp_math_scaled_mode;
  opt->error_line = 79;
  opt->half_error_line = 50;
  opt->max_print_line = 100;
  opt->print_found_names = 0;
  opt->utf8_mode = 0;
  opt->userdata = &ctx;
  opt->find_file = find_file_cb;
  opt->make_text = make_text_cb;

  MP mp = mp_initialize(opt);
  if (mp == nullptr) {
    out.error = "MetaPost initialization failed";
    return out;
  }

  // Load the compatibility prelude (textext, TEX, ...) before user code.
  std::string src = "input micropost;\n";
  src += strip_verbatimtex(source);
  const int status = mp_execute(mp, const_cast<char*>(src.c_str()), src.size());

  mp_run_data* run = mp_rundata(mp);
  std::string log;
  if (run->term_out.data && run->term_out.used) log.append(run->term_out.data, run->term_out.used);
  if (run->error_out.data && run->error_out.used) {
    if (!log.empty() && log.back() != '\n') log += '\n';
    log.append(run->error_out.data, run->error_out.used);
  }
  if (run->log_out.data && run->log_out.used) {
    // The log tends to duplicate the terminal output; keep it only when the
    // terminal was silent.
    if (log.empty()) log.append(run->log_out.data, run->log_out.used);
  }
  out.log = log;

  if (status >= mp_error_message_issued) {
    out.error = log.empty() ? "MetaPost reported an error" : log;
    mp_finish(mp);
    return out;
  }

  std::vector<mp_edge_object*> edges;
  for (mp_edge_object* e = run->edges; e != nullptr; e = e->next) edges.push_back(e);
  run->edges = nullptr;

  if (edges.empty()) {
    out.error = "MetaPost produced no figure (use beginfig ... endfig)";
    if (!log.empty()) out.error += "\n" + log;
    mp_finish(mp);
    return out;
  }

  if (!ps) {
    out.data = export_svg(edges, ctx.labels, opts.background, margin, out_w, out_h);
  } else {
    out.data = export_ps(edges, ctx.labels, opts.background);
  }
  out.ok = true;

  for (mp_edge_object* e : edges) mp_gr_toss_objects(e);
  mp_finish(mp);
  return out;
}

}  // namespace

MpOutcome mplib_render(const std::string& source, bool ps, const MpRenderOptions& opts) {
  return run_mp_render(source, ps, opts, 1.0, nullptr, nullptr);
}

MpInlineResult mplib_render_inline_figure(const std::string& setup, const std::string& snippet,
                                          float label_size_pt) {
  MpInlineResult out;
  std::string src = setup;
  src += "\npicture mpinlinefig;\nmpinlinefig := image(\n";
  src += "  if known byrneLoaded: startOffspringPictureMode; fi;\n";
  src += snippet;
  src += "\n  if known byrneLoaded: stopOffspringPictureMode; fi;\n";
  src += ");\nbeginfig(1);\n  draw mpinlinefig;\nendfig;\n";
  MpRenderOptions ro;
  if (label_size_pt > 0) ro.label_size_pt = label_size_pt;
  double w = 0.0, h = 0.0;
  MpOutcome res = run_mp_render(src, false, ro, 0.0, &w, &h);
  if (!res.ok) {
    out.error = res.error;
    return out;
  }
  const std::string& svg = res.data;
  const size_t open_end = svg.find('>');
  const size_t close = svg.rfind("</svg>");
  if (open_end == std::string::npos || close == std::string::npos || close <= open_end) {
    out.error = "could not parse inline MetaPost SVG";
    return out;
  }
  out.svg_inner = svg.substr(open_end + 1, close - (open_end + 1));
  out.width = w;
  out.height = h;
  out.ok = true;
  return out;
}

}  // namespace micropost
