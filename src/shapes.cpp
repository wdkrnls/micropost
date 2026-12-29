#include "shapes.h"

#include <cmath>
#include <cstdio>

namespace micropost {

namespace {

std::string num(double v) {
  char buf[64];
  std::snprintf(buf, sizeof(buf), "%.3f", v);
  // Trim trailing zeros but keep at least one decimal place out of the way.
  std::string s(buf);
  if (s.find('.') != std::string::npos) {
    while (!s.empty() && s.back() == '0') s.pop_back();
    if (!s.empty() && s.back() == '.') s.pop_back();
  }
  if (s == "-0") s = "0";
  return s;
}

std::string hex_color(uint32_t c) {
  char buf[16];
  std::snprintf(buf, sizeof(buf), "#%06x", c & 0xFFFFFFu);
  return buf;
}

double alpha_of(uint32_t c) { return static_cast<double>((c >> 24) & 0xFFu) / 255.0; }

const char* svg_cap(int cap) {
  switch (cap) {
    case 1: return "round";
    case 2: return "square";
    default: return "butt";
  }
}

const char* svg_join(int join) {
  switch (join) {
    case 1: return "round";
    case 2: return "bevel";
    default: return "miter";
  }
}

// PostScript linejoin: 0 miter, 1 round, 2 bevel -- the same numbers.
// PostScript linecap: 0 butt, 1 round, 2 square -- the same numbers.

void append_ps_path_with_quad(std::string& out, const std::vector<Segment>& path) {
  float cx = 0, cy = 0;
  for (const auto& s : path) {
    switch (s.cmd) {
      case Segment::MOVE:
        out += num(s.c[0]); out += ' '; out += num(s.c[1]); out += " moveto\n";
        cx = s.c[0]; cy = s.c[1];
        break;
      case Segment::LINE:
        out += num(s.c[0]); out += ' '; out += num(s.c[1]); out += " lineto\n";
        cx = s.c[0]; cy = s.c[1];
        break;
      case Segment::CUBIC:
        out += num(s.c[0]); out += ' '; out += num(s.c[1]); out += ' ';
        out += num(s.c[2]); out += ' '; out += num(s.c[3]); out += ' ';
        out += num(s.c[4]); out += ' '; out += num(s.c[5]); out += " curveto\n";
        cx = s.c[4]; cy = s.c[5];
        break;
      case Segment::QUAD: {
        // Raise the quadratic to a cubic: P0, P0+2/3(Q-P0), P2+2/3(Q-P2), P2.
        const float qx = s.c[0], qy = s.c[1], px = s.c[2], py = s.c[3];
        const float c1x = cx + 2.0f / 3.0f * (qx - cx);
        const float c1y = cy + 2.0f / 3.0f * (qy - cy);
        const float c2x = px + 2.0f / 3.0f * (qx - px);
        const float c2y = py + 2.0f / 3.0f * (qy - py);
        out += num(c1x); out += ' '; out += num(c1y); out += ' ';
        out += num(c2x); out += ' '; out += num(c2y); out += ' ';
        out += num(px); out += ' '; out += num(py); out += " curveto\n";
        cx = px; cy = py;
      } break;
      case Segment::CLOSE:
        out += "closepath\n";
        break;
    }
  }
}

void append_ps_paint(std::string& out, const Shape& shape, bool do_fill) {
  const uint32_t col = do_fill ? shape.fill_argb : shape.stroke_argb;
  const double r = ((col >> 16) & 0xFF) / 255.0;
  const double g = ((col >> 8) & 0xFF) / 255.0;
  const double b = (col & 0xFF) / 255.0;
  out += "gsave\n";
  char buf[128];
  std::snprintf(buf, sizeof(buf), "%.4f %.4f %.4f setrgbcolor\n", r, g, b);
  out += buf;
  if (do_fill) {
    out += "newpath\n";
    append_ps_path_with_quad(out, shape.path);
    out += "fill\n";
  } else {
    std::snprintf(buf, sizeof(buf), "%.4f setlinewidth\n", shape.line_width);
    out += buf;
    std::snprintf(buf, sizeof(buf), "%d setlinecap %d setlinejoin %.3f setmiterlimit\n",
                  shape.cap, shape.join, shape.miter_limit);
    out += buf;
    if (!shape.dash.empty()) {
      out += '[';
      for (float d : shape.dash) { out += num(d); out += ' '; }
      out += "] "; out += num(shape.dash_offset); out += " setdash\n";
    }
    out += "newpath\n";
    append_ps_path_with_quad(out, shape.path);
    out += "stroke\n";
  }
  out += "grestore\n";
}

}  // namespace

std::string svg_path_data(const std::vector<Segment>& path) {
  std::string d;
  for (const auto& s : path) {
    switch (s.cmd) {
      case Segment::MOVE:
        d += 'M'; d += num(s.c[0]); d += ' '; d += num(s.c[1]);
        break;
      case Segment::LINE:
        d += 'L'; d += num(s.c[0]); d += ' '; d += num(s.c[1]);
        break;
      case Segment::CUBIC:
        d += 'C'; d += num(s.c[0]); d += ' '; d += num(s.c[1]); d += ' ';
        d += num(s.c[2]); d += ' '; d += num(s.c[3]); d += ' ';
        d += num(s.c[4]); d += ' '; d += num(s.c[5]);
        break;
      case Segment::QUAD:
        d += 'Q'; d += num(s.c[0]); d += ' '; d += num(s.c[1]); d += ' ';
        d += num(s.c[2]); d += ' '; d += num(s.c[3]);
        break;
      case Segment::CLOSE:
        d += 'Z';
        break;
    }
    // A space separates commands when the next number follows a letter
    // without arguments; harmless otherwise, and the output stays readable.
  }
  return d;
}

std::string ps_path_ops(const std::vector<Segment>& path) {
  std::string out;
  append_ps_path_with_quad(out, path);
  return out;
}

void append_svg_shapes(std::string& out, const ShapeList& list) {
  for (const auto& shape : list.shapes) {
    if (shape.image) {
      out += "<g transform=\"translate(" + num(shape.image_x) + "," +
             num(shape.image_y + shape.image_h) + ") scale(1,-1)\">\n";
      out += "<svg x=\"0\" y=\"0\" width=\"" + num(shape.image_w) + "\" height=\"" +
             num(shape.image_h) + "\" viewBox=\"0 0 " + num(shape.image_vw) + " " +
             num(shape.image_vh) + "\" preserveAspectRatio=\"none\">\n";
      out += shape.image_svg;
      out += "\n</svg>\n</g>\n";
      continue;
    }
    if (shape.path.empty()) continue;
    const std::string d = svg_path_data(shape.path);
    if (shape.fill) {
      char buf[128];
      std::snprintf(buf, sizeof(buf), "%.3f", alpha_of(shape.fill_argb));
      out += "<path d=\"" + d + "\" fill=\"" + hex_color(shape.fill_argb) +
             "\" fill-opacity=\"" + buf + "\" stroke=\"none\"/>\n";
    }
    if (shape.stroke) {
      char buf[128];
      out += "<path d=\"" + d + "\" fill=\"none\" stroke=\"" +
             hex_color(shape.stroke_argb) + "\" stroke-opacity=\"";
      std::snprintf(buf, sizeof(buf), "%.3f", alpha_of(shape.stroke_argb));
      out += buf;
      std::snprintf(buf, sizeof(buf), "%.3f", shape.line_width);
      out += "\" stroke-width=\"" + std::string(buf) + "\" stroke-linecap=\"" +
             svg_cap(shape.cap) + "\" stroke-linejoin=\"" + svg_join(shape.join) + "\"";
      std::snprintf(buf, sizeof(buf), "%.3f", shape.miter_limit);
      out += " stroke-miterlimit=\"" + std::string(buf) + "\"";
      if (!shape.dash.empty()) {
        out += " stroke-dasharray=\"";
        for (std::size_t i = 0; i < shape.dash.size(); i++) {
          if (i) out += ' ';
          out += num(shape.dash[i]);
        }
        out += '"';
        if (shape.dash_offset != 0.f) {
          out += " stroke-dashoffset=\"" + num(shape.dash_offset) + '"';
        }
      }
      out += "/>\n";
    }
  }
}

void append_ps_shapes(std::string& out, const ShapeList& list) {
  for (const auto& shape : list.shapes) {
    if (shape.image) continue;  // inline MetaPost figures are currently SVG-only
    if (shape.path.empty()) continue;
    if (shape.fill) append_ps_paint(out, shape, true);
    if (shape.stroke) append_ps_paint(out, shape, false);
  }
}

}  // namespace micropost
