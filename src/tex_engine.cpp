#include "tex_engine.h"

#include <ft2build.h>
#include FT_COLOR_H
#include FT_FREETYPE_H
#include FT_OUTLINE_H

#include <algorithm>
#include <cmath>
#include <cstdio>
#include <cstdlib>
#include <filesystem>
#include <fstream>
#include <memory>
#include <sstream>
#include <string>
#include <unordered_map>
#include <vector>

#include "atom/font_family_atom.h"
#include "atom/image_atom.h"
#include "atom/mark_atom.h"
#include "front/front.h"
#include "front/input_mode.h"
#include "front/packages.h"
#include "graphic/font_style.h"
#include "graphic/graphic.h"
#include "graphic/graphic_recorder.h"
#include "microtex.h"
#include "render/render.h"
#include "unimath/font_src.h"

using namespace microtex;
namespace fs = std::filesystem;

namespace micropost {

namespace {

// ---- text layout: FreeType outlines (after MicroTeX's example/svg) --------

struct Face {
  FT_Face face = nullptr;
  float unitsPerEm = 1000;
  const FT_Color* palette = nullptr;
  unsigned paletteSize = 0;
};

class TextFonts {
public:
  ~TextFonts() {
    for (auto& f : _all) FT_Done_Face(f.face);
    if (_library != nullptr) FT_Done_FreeType(_library);
  }

  bool init() { return FT_Init_FreeType(&_library) == 0; }

  int load(const std::string& file) {
    if (file.empty()) return -1;
    Face f;
    if (FT_New_Face(_library, file.c_str(), 0, &f.face) != 0) return -1;
    FT_Select_Charmap(f.face, FT_ENCODING_UNICODE);
    f.unitsPerEm = f.face->units_per_EM > 0 ? static_cast<float>(f.face->units_per_EM) : 1000.f;
    FT_Palette_Data data;
    FT_Color* palette = nullptr;
    if (FT_Palette_Data_Get(f.face, &data) == 0 && data.num_palettes > 0 &&
        FT_Palette_Select(f.face, 0, &palette) == 0) {
      f.palette = palette;
      f.paletteSize = data.num_palette_entries;
    }
    _all.push_back(f);
    return static_cast<int>(_all.size()) - 1;
  }

  void setStyles(int roman, int bold, int italic, int boldItalic, int sans, int mono) {
    _roman = roman; _bold = bold; _italic = italic; _boldItalic = boldItalic;
    _sans = sans; _mono = mono;
  }
  void addFallback(int face) { _fallbacks.push_back(face); }

  const Face* find(FontStyle style, c32 cp, FT_UInt& glyph, bool emoji = false) const {
    int own = _roman;
    if (isMono(style)) own = _mono;
    else if (isSansSerif(style)) own = _sans;
    else if (isBold(style) && isItalic(style)) own = _boldItalic;
    else if (isBold(style)) own = _bold;
    else if (isItalic(style)) own = _italic;
    std::vector<int> order;
    if (emoji) {
      for (const int i : _fallbacks) {
        if (_all[static_cast<std::size_t>(i)].palette != nullptr) order.push_back(i);
      }
    }
    order.push_back(own);
    order.push_back(_roman);
    order.insert(order.end(), _fallbacks.begin(), _fallbacks.end());
    for (const int i : order) {
      if (i < 0) continue;
      glyph = FT_Get_Char_Index(_all[static_cast<std::size_t>(i)].face, cp);
      if (glyph != 0) return &_all[static_cast<std::size_t>(i)];
    }
    return nullptr;
  }

  const Face* primary(FontStyle style) const {
    int own = isMono(style) ? _mono : isSansSerif(style) ? _sans : _roman;
    if (own < 0) own = _roman;
    return own < 0 ? nullptr : &_all[static_cast<std::size_t>(own)];
  }

private:
  FT_Library _library = nullptr;
  std::vector<Face> _all;
  int _roman = -1, _bold = -1, _italic = -1, _boldItalic = -1, _sans = -1, _mono = -1;
  std::vector<int> _fallbacks;
};

TextFonts* gFonts = nullptr;

std::vector<c32> decode(const std::string& s) {
  std::vector<c32> out;
  for (std::size_t i = 0; i < s.size();) {
    const unsigned char c = static_cast<unsigned char>(s[i]);
    const int n = c < 0x80 ? 1 : c < 0xE0 ? 2 : c < 0xF0 ? 3 : 4;
    c32 cp = n == 1 ? c : n == 2 ? (c & 0x1F) : n == 3 ? (c & 0x0F) : (c & 0x07);
    for (int k = 1; k < n && i + k < s.size(); k++)
      cp = (cp << 6) | (static_cast<unsigned char>(s[i + k]) & 0x3F);
    out.push_back(cp);
    i += n;
  }
  return out;
}

bool zeroWidth(c32 cp) { return cp == 0x200D || (cp >= 0xFE00 && cp <= 0xFE0F) || cp == 0x200B; }

class OutlineText : public TextLayout {
public:
  OutlineText(std::string src, FontStyle style, float size)
      : _chars(decode(src)), _style(style), _size(size) {}

  void getBounds(Rect& bounds) override {
    const Face* p = gFonts->primary(_style);
    const float scale = p != nullptr ? _size / p->unitsPerEm : 0.f;
    const float ascent = p != nullptr ? static_cast<float>(p->face->ascender) * scale : _size * 0.8f;
    const float descent = p != nullptr ? -static_cast<float>(p->face->descender) * scale : _size * 0.2f;
    float width = 0;
    for (std::size_t i = 0; i < _chars.size(); i++) width += advance(i);
    bounds.x = 0;
    bounds.y = -ascent;
    bounds.w = width;
    bounds.h = ascent + descent;
  }

  void draw(Graphics2D& g2, float x, float y) override {
    float pen = x;
    for (std::size_t i = 0; i < _chars.size(); i++) {
      const c32 cp = _chars[i];
      FT_UInt glyph = 0;
      const Face* f = gFonts->find(_style, cp, glyph, emojiForm(i));
      if (f != nullptr && !zeroWidth(cp)) {
        bool layered = false;
        if (f->palette != nullptr) {
          const color text = g2.getColor();
          FT_LayerIterator it;
          it.p = nullptr;
          FT_UInt layer = 0, index = 0;
          while (FT_Get_Color_Glyph_Layer(f->face, glyph, &layer, &index, &it)) {
            layered = true;
            g2.setColor(index < f->paletteSize ? argb(f->palette[index]) : text);
            fill(g2, *f, layer, pen, y);
          }
          g2.setColor(text);
        }
        if (!layered) fill(g2, *f, glyph, pen, y);
      }
      pen += advance(i);
    }
  }

private:
  struct Pen {
    Graphics2D* g2;
    float x, y, scale;
    bool open = false;
  };

  static color argb(const FT_Color& c) {
    return (static_cast<color>(c.alpha) << 24) | (static_cast<color>(c.red) << 16) |
           (static_cast<color>(c.green) << 8) | c.blue;
  }

  void fill(Graphics2D& g2, const Face& f, FT_UInt glyph, float x, float y) const {
    if (FT_Load_Glyph(f.face, glyph, FT_LOAD_NO_SCALE | FT_LOAD_NO_HINTING | FT_LOAD_NO_BITMAP) != 0)
      return;
    Pen p{&g2, x, y, _size / f.unitsPerEm};
    FT_Outline_Funcs funcs{moveTo, lineTo, conicTo, cubicTo, 0, 0};
    g2.beginPath(-1);
    FT_Outline_Decompose(&f.face->glyph->outline, &funcs, &p);
    if (p.open) g2.closePath();
    g2.fillPath(-1);
  }

  static float px(const Pen& p, const FT_Vector* v) { return p.x + static_cast<float>(v->x) * p.scale; }
  static float py(const Pen& p, const FT_Vector* v) { return p.y - static_cast<float>(v->y) * p.scale; }

  static int moveTo(const FT_Vector* to, void* user) {
    auto* p = static_cast<Pen*>(user);
    if (p->open) p->g2->closePath();
    p->g2->moveTo(px(*p, to), py(*p, to));
    p->open = true;
    return 0;
  }
  static int lineTo(const FT_Vector* to, void* user) {
    auto* p = static_cast<Pen*>(user);
    p->g2->lineTo(px(*p, to), py(*p, to));
    return 0;
  }
  static int conicTo(const FT_Vector* c, const FT_Vector* to, void* user) {
    auto* p = static_cast<Pen*>(user);
    p->g2->quadTo(px(*p, c), py(*p, c), px(*p, to), py(*p, to));
    return 0;
  }
  static int cubicTo(const FT_Vector* c1, const FT_Vector* c2, const FT_Vector* to, void* user) {
    auto* p = static_cast<Pen*>(user);
    p->g2->cubicTo(px(*p, c1), py(*p, c1), px(*p, c2), py(*p, c2), px(*p, to), py(*p, to));
    return 0;
  }

  bool emojiForm(std::size_t i) const {
    return i + 1 < _chars.size() && _chars[i + 1] == 0xFE0F;
  }

  float advance(std::size_t i) const {
    const c32 cp = _chars[i];
    if (zeroWidth(cp)) return 0.f;
    FT_UInt glyph = 0;
    const Face* f = gFonts->find(_style, cp, glyph, emojiForm(i));
    if (f == nullptr) return _size * 0.5f;
    if (FT_Load_Glyph(f->face, glyph, FT_LOAD_NO_SCALE | FT_LOAD_NO_HINTING | FT_LOAD_NO_BITMAP) != 0)
      return 0.f;
    return static_cast<float>(f->face->glyph->metrics.horiAdvance) * _size / f->unitsPerEm;
  }

  std::vector<c32> _chars;
  FontStyle _style;
  float _size;
};

class Platform : public PlatformFactory {
public:
  sptr<Font> createFont(const std::string& file) override { return sptrOf<RecordedFont>(file); }
  sptr<TextLayout> createTextLayout(const std::string& src, FontStyle style, float size) override {
    return sptrOf<OutlineText>(src, style, size);
  }
};

std::string readFile(const fs::path& path) {
  std::ifstream in(path, std::ios::binary);
  std::stringstream text;
  text << in.rdbuf();
  return text.str();
}

std::string sibling(const std::string& regular, const char* style) {
  const auto at = regular.rfind("Regular");
  if (at == std::string::npos) return "";
  std::string s = regular;
  s.replace(at, 7, style);
  return fs::exists(s) ? s : "";
}

// ---- state ---------------------------------------------------------------

struct TexState {
  bool inited = false;
  bool platform_registered = false;
  std::unique_ptr<TextFonts> fonts;
};

TexState g_tex;

// ---- record conversion ---------------------------------------------------

struct PathBuilder {
  std::vector<Segment> segs;
  void move(float x, float y) { Segment s; s.cmd = Segment::MOVE; s.c[0] = x; s.c[1] = y; segs.push_back(s); }
  void line(float x, float y) { Segment s; s.cmd = Segment::LINE; s.c[0] = x; s.c[1] = y; segs.push_back(s); }
  void cubic(float x1, float y1, float x2, float y2, float x3, float y3) {
    Segment s; s.cmd = Segment::CUBIC;
    s.c[0]=x1; s.c[1]=y1; s.c[2]=x2; s.c[3]=y2; s.c[4]=x3; s.c[5]=y3;
    segs.push_back(s);
  }
  void close() { Segment s; s.cmd = Segment::CLOSE; segs.push_back(s); }
};

void append_rect(PathBuilder& b, float x, float y, float w, float h) {
  b.move(x, y); b.line(x + w, y); b.line(x + w, y + h); b.line(x, y + h); b.close();
}

void append_round_rect(PathBuilder& b, float x, float y, float w, float h, float rx, float ry) {
  rx = std::max(0.0f, std::min(rx, w * 0.5f));
  ry = std::max(0.0f, std::min(ry, h * 0.5f));
  if (rx <= 0 || ry <= 0) { append_rect(b, x, y, w, h); return; }
  constexpr float k = 0.5522847498f;
  const float kx = rx * k, ky = ry * k;
  b.move(x + rx, y);
  b.line(x + w - rx, y);
  b.cubic(x + w - rx + kx, y, x + w, y + ry - ky, x + w, y + ry);
  b.line(x + w, y + h - ry);
  b.cubic(x + w, y + h - ry + ky, x + w - rx + kx, y + h, x + w - rx, y + h);
  b.line(x + rx, y + h);
  b.cubic(x + rx - kx, y + h, x, y + h - ry + ky, x, y + h - ry);
  b.line(x, y + ry);
  b.cubic(x, y + ry - ky, x + rx - kx, y, x + rx, y);
  b.close();
}

// Turn MicroTeX's recorder records (y-down, top of formula at y=0, baseline at
// y=ascent) into y-up shapes whose origin is the baseline.
ShapeList records_to_shapes_full(
    const std::vector<DrawRecord>& records, float ascent,
    const std::unordered_map<std::string, const InlineImageDef*>* inline_images = nullptr) {
  ShapeList out;
  const auto up = [ascent](float y) { return ascent - y; };
  for (const auto& r : records) {
    switch (r.type) {
      case DrawRecord::PATH:
      case DrawRecord::STROKE_PATH: {
        Shape s;
        const bool stroke = r.type == DrawRecord::STROKE_PATH;
        s.fill = !stroke;
        s.stroke = stroke;
        s.fill_argb = s.stroke_argb = r.col;
        s.line_width = r.line_width;
        // Map MicroTeX's cap/join enums to our 0/1/2 convention.
        // Cap enum: BUTT=0, ROUND=1, SQUARE=2 (same).
        s.cap = r.cap;
        // Join enum: BEVEL=0, MITER=1, ROUND=2 -> bevel=2, miter=0, round=1.
        s.join = r.join == 0 ? 2 : r.join == 1 ? 0 : 1;

        PathBuilder b;
        float px = 0, py = 0;
        bool have = false;
        for (const auto& seg : r.path_segments) {
          const float* c = seg.coords;
          switch (seg.cmd) {
            case DrawRecord::PathSegment::MOVE:
              b.move(c[0], up(c[1]));
              px = c[0]; py = up(c[1]); have = true;
              break;
            case DrawRecord::PathSegment::LINE_TO:
              b.line(c[0], up(c[1]));
              px = c[0]; py = up(c[1]);
              break;
            case DrawRecord::PathSegment::CUBIC:
              b.cubic(c[0], up(c[1]), c[2], up(c[3]), c[4], up(c[5]));
              px = c[4]; py = up(c[5]);
              break;
            case DrawRecord::PathSegment::QUAD: {
              if (!have) { px = 0; py = 0; }
              const float qx = c[0], qy = up(c[1]);
              const float ex = c[2], ey = up(c[3]);
              const float c1x = px + 2.0f / 3.0f * (qx - px);
              const float c1y = py + 2.0f / 3.0f * (qy - py);
              const float c2x = ex + 2.0f / 3.0f * (qx - ex);
              const float c2y = ey + 2.0f / 3.0f * (qy - ey);
              b.cubic(c1x, c1y, c2x, c2y, ex, ey);
              px = ex; py = ey;
            } break;
            case DrawRecord::PathSegment::CLOSE:
              b.close();
              break;
          }
        }
        s.path = std::move(b.segs);
        out.shapes.push_back(std::move(s));
      } break;
      case DrawRecord::LINE: {
        Shape s;
        s.fill = false; s.stroke = true;
        s.stroke_argb = r.col;
        s.line_width = r.line_width;
        s.cap = 0;
        PathBuilder b;
        b.move(r.x1, up(r.y1));
        b.line(r.x2, up(r.y2));
        s.path = std::move(b.segs);
        out.shapes.push_back(std::move(s));
      } break;
      case DrawRecord::RECT:
      case DrawRecord::FILL_RECT: {
        Shape s;
        const bool fill = r.type == DrawRecord::FILL_RECT;
        s.fill = fill; s.stroke = !fill;
        s.fill_argb = s.stroke_argb = r.col;
        s.line_width = r.line_width;
        s.cap = 0;
        PathBuilder b;
        const float x = r.x, y = up(r.y + r.height), w = r.width, h = r.height;
        append_rect(b, x, y, w, h);
        s.path = std::move(b.segs);
        out.shapes.push_back(std::move(s));
      } break;
      case DrawRecord::ROUND_RECT:
      case DrawRecord::FILL_ROUND_RECT: {
        Shape s;
        const bool fill = r.type == DrawRecord::FILL_ROUND_RECT;
        s.fill = fill; s.stroke = !fill;
        s.fill_argb = s.stroke_argb = r.col;
        s.line_width = r.line_width;
        s.cap = 0;
        PathBuilder b;
        const float x = r.x, y = up(r.y + r.height), w = r.width, h = r.height;
        append_round_rect(b, x, y, w, h, r.rx, r.ry);
        s.path = std::move(b.segs);
        out.shapes.push_back(std::move(s));
      } break;
      case DrawRecord::IMAGE: {
        if (inline_images == nullptr) break;
        auto it = inline_images->find(r.image_ref);
        if (it == inline_images->end() || it->second == nullptr) break;
        const InlineImageDef& def = *it->second;
        Shape s;
        s.image = true;
        s.image_x = r.x;
        s.image_y = ascent - (r.y + r.height);
        s.image_w = r.width;
        s.image_h = r.height;
        s.image_vw = def.natural_w;
        s.image_vh = def.natural_h;
        s.image_svg = def.svg_inner;
        out.shapes.push_back(std::move(s));
      } break;
      default:
        break;
    }
  }
  return out;
}

bool parse_hex_color(const std::string& s, double& r, double& g, double& b) {
  if (s.size() != 7 || s[0] != '#') return false;
  unsigned v = 0;
  if (std::sscanf(s.c_str() + 1, "%06x", &v) != 1) return false;
  r = ((v >> 16) & 0xFF) / 255.0;
  g = ((v >> 8) & 0xFF) / 255.0;
  b = (v & 0xFF) / 255.0;
  return true;
}

}  // namespace

bool tex_init(const std::string& res_dir, std::string& error) {
  if (g_tex.inited) return true;
  try {
    const fs::path res(res_dir);
    const fs::path texdir = res / "tex";
    if (!fs::exists(texdir / "prelude.tex")) {
      error = "MicroTeX prelude.tex not found in " + texdir.string();
      return false;
    }
    const fs::path math_font = res / "fonts/lm-math/latinmodern-math.otf";
    const fs::path text_font = res / "fonts/xits/XITS-Regular.otf";
    const fs::path sans_font = res / "fonts/firamath/FiraMath-Regular.otf";
    if (!fs::exists(math_font)) {
      error = "MicroTeX math font not found at " + math_font.string();
      return false;
    }
    if (!fs::exists(text_font)) {
      error = "MicroTeX text font not found at " + text_font.string();
      return false;
    }

    front::setPrelude(readFile(texdir / "prelude.tex"));
    for (const auto& entry : fs::directory_iterator(texdir)) {
      if (entry.path().extension() == ".sty") {
        front::registerPackage(entry.path().stem().string(), readFile(entry.path()));
      }
    }

    g_tex.fonts = std::make_unique<TextFonts>();
    gFonts = g_tex.fonts.get();
    if (!g_tex.fonts->init()) {
      error = "FreeType did not start";
      tex_shutdown();
      return false;
    }
    const std::string text_str = text_font.string();
    const int roman = g_tex.fonts->load(text_str);
    if (roman < 0) {
      error = "cannot read text font " + text_str;
      tex_shutdown();
      return false;
    }
    const auto orRoman = [&](int face) { return face < 0 ? roman : face; };
    g_tex.fonts->setStyles(
        roman,
        orRoman(g_tex.fonts->load(sibling(text_str, "Bold"))),
        orRoman(g_tex.fonts->load(sibling(text_str, "Italic"))),
        orRoman(g_tex.fonts->load(sibling(text_str, "BoldItalic"))),
        orRoman(g_tex.fonts->load(fs::exists(sans_font) ? sans_font.string() : "")),
        roman);

    if (!g_tex.platform_registered) {
      PlatformFactory::registerFactory("micropost", std::make_unique<Platform>());
      PlatformFactory::activate("micropost");
      g_tex.platform_registered = true;
    }
    MicroTeX::init(FontSrcOtf(math_font.string()));
    if (!MicroTeX::isInited()) {
      error = "MicroTeX failed to initialize";
      tex_shutdown();
      return false;
    }
    register_mark_macro();
    register_font_family_macro();
    register_image_macros();
    MicroTeX::setRenderGlyphUsePath(true);
    g_tex.inited = true;
    return true;
  } catch (const std::exception& e) {
    error = e.what();
    return false;
  }
}

void tex_shutdown() {
  if (g_tex.inited) {
    try { MicroTeX::release(); } catch (...) {}
    g_tex.inited = false;
  }
  gFonts = nullptr;
  g_tex.fonts.reset();
}

bool tex_available() { return g_tex.inited; }

TexOutcome tex_render_standalone(const std::string& tex, bool ps, const TexRenderOptions& opts) {
  TexOutcome out;
  if (!g_tex.inited) {
    out.error = "MicroTeX engine is not initialized";
    return out;
  }
  try {
    const InputMode mode = opts.mode == 1 ? InputMode::mixed
                          : opts.mode == 2 ? InputMode::document
                                           : InputMode::math;
    std::unique_ptr<Render> render(MicroTeX::parse(
        tex, opts.width, opts.size, opts.size / 3.0f, 0xFF000000u, true,
        OverrideTeXStyle{opts.display, TexStyle::display}, "", "", mode));
    for (const auto& d : front::lastDiagnostics().items()) {
      out.warnings.push_back(std::to_string(d.span.line) + ":" +
                             std::to_string(d.span.col) + ": " + d.message);
    }
    if (!render) {
      out.error = "nothing to draw";
      return out;
    }
    Graphics2D_Recorder recorder;
    render->draw(recorder, 0, 0);
    const float width = static_cast<float>(render->getWidth());
    const float height = static_cast<float>(render->getHeight());
    const float depth = static_cast<float>(render->getDepth());
    const float ascent = height - depth;
    const ShapeList shapes = records_to_shapes_full(recorder.records(), ascent);
    const float pad = opts.size / 4.0f;
    const float page_w = width + 2.0f * pad;
    const float page_h = height + 2.0f * pad;

    if (!ps) {
      char buf[512];
      std::string s;
      std::snprintf(buf, sizeof(buf),
                    "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%.3f\" height=\"%.3f\" "
                    "viewBox=\"0 0 %.3f %.3f\">\n",
                    page_w, page_h, page_w, page_h);
      s += buf;
      if (!opts.background.empty()) {
        s += "<rect x=\"0\" y=\"0\" width=\"" + std::to_string(page_w) + "\" height=\"" +
             std::to_string(page_h) + "\" fill=\"" + opts.background + "\"/>\n";
      }
      std::snprintf(buf, sizeof(buf), "<g transform=\"translate(%.3f,%.3f) scale(1,-1)\">\n",
                    pad, pad + ascent);
      s += buf;
      append_svg_shapes(s, shapes);
      s += "</g>\n</svg>\n";
      out.data = std::move(s);
      out.ok = true;
    } else {
      char buf[256];
      std::string s;
      s += "%!PS-Adobe-3.0 EPSF-3.0\n";
      s += "%%Creator: MicroPost (MicroTeX)\n";
      std::snprintf(buf, sizeof(buf), "%%%%BoundingBox: 0 0 %d %d\n",
                    static_cast<int>(std::ceil(page_w)), static_cast<int>(std::ceil(page_h)));
      s += buf;
      s += "%%EndComments\n";
      double br = 0, bg = 0, bb = 0;
      if (!opts.background.empty() && parse_hex_color(opts.background, br, bg, bb)) {
        std::snprintf(buf, sizeof(buf),
                      "%.4f %.4f %.4f setrgbcolor 0 0 %.3f %.3f rectfill\n", br, bg, bb, page_w, page_h);
        s += buf;
      }
      std::snprintf(buf, sizeof(buf), "gsave %.3f %.3f translate\n", pad, pad + depth);
      s += buf;
      append_ps_shapes(s, shapes);
      s += "grestore\nshowpage\n%%EOF\n";
      out.data = std::move(s);
      out.ok = true;
    }
  } catch (const std::exception& e) {
    out.error = e.what();
  }
  return out;
}


TexOutcome tex_render_line(const std::string& line, bool ps, const TexRenderOptions& opts,
                           const std::vector<InlineImageDef>& images) {
  TexOutcome out;
  if (!g_tex.inited) {
    out.error = "MicroTeX engine is not initialized";
    return out;
  }
  if (ps) {
    out.error = "inline figure lines currently support SVG output only";
    return out;
  }
  try {
    std::unordered_map<std::string, const InlineImageDef*> by_name;
    for (const auto& im : images) by_name[im.name] = &im;

    std::vector<InlineImageDef> resolved;
    std::string processed;
    processed.reserve(line.size() + 256);
    const std::string macro = "\\mpfig{";
    size_t pos = 0;
    int occurrence = 0;
    for (;;) {
      const size_t at = line.find(macro, pos);
      if (at == std::string::npos) {
        processed.append(line, pos, std::string::npos);
        break;
      }
      processed.append(line, pos, at - pos);
      const size_t start = at + macro.size();
      const size_t end = line.find('}', start);
      if (end == std::string::npos) {
        out.error = "unterminated \\mpfig{...} in line";
        return out;
      }
      std::string name = line.substr(start, end - start);
      // trim whitespace around the name
      size_t a = 0, b = name.size();
      while (a < b && (name[a] == ' ' || name[a] == '\t' || name[a] == '\n')) ++a;
      while (b > a && (name[b - 1] == ' ' || name[b - 1] == '\t' || name[b - 1] == '\n')) --b;
      name = name.substr(a, b - a);
      auto it = by_name.find(name);
      if (it == by_name.end()) {
        out.error = "unknown inline figure: " + name;
        return out;
      }
      InlineImageDef def = *it->second;
      float scale = def.scale;
      if (!(scale > 0.0f)) scale = 1.0f;
      char ref[64];
      std::snprintf(ref, sizeof(ref), "mpinline%d", occurrence);
      const std::string ref_s(ref);
      // Give clip-path ids inside the embedded SVG unique names per occurrence.
      const std::string old_id = "mpclip";
      const std::string new_id = ref_s + "clip";
      size_t p = 0;
      while ((p = def.svg_inner.find(old_id, p)) != std::string::npos) {
        def.svg_inner.replace(p, old_id.size(), new_id);
        p += new_id.size();
      }
      resolved.push_back(std::move(def));
      const InlineImageDef& stored = resolved.back();
      char g[160];
      std::snprintf(g, sizeof(g), "\\vcenter{\\gmgraphics{%s}{%.4f}{%.4f}}",
                    ref_s.c_str(), stored.natural_w * scale, stored.natural_h * scale);
      processed += g;
      pos = end + 1;
      occurrence++;
    }

    std::unordered_map<std::string, const InlineImageDef*> by_ref;
    for (size_t i = 0; i < resolved.size(); i++) {
      char ref[64];
      std::snprintf(ref, sizeof(ref), "mpinline%zu", i);
      by_ref[ref] = &resolved[i];
    }

    std::unique_ptr<Render> render(MicroTeX::parse(
        processed, opts.width, opts.size, opts.size / 3.0f, 0xFF000000u, true,
        OverrideTeXStyle{false, TexStyle::text}, "", "", InputMode::mixed));
    for (const auto& d : front::lastDiagnostics().items()) {
      out.warnings.push_back(std::to_string(d.span.line) + ":" +
                             std::to_string(d.span.col) + ": " + d.message);
    }
    if (!render) {
      out.error = "nothing to draw";
      return out;
    }
    Graphics2D_Recorder recorder;
    render->draw(recorder, 0, 0);
    const float width = static_cast<float>(render->getWidth());
    const float height = static_cast<float>(render->getHeight());
    const float depth = static_cast<float>(render->getDepth());
    const float ascent = height - depth;
    const ShapeList shapes = records_to_shapes_full(recorder.records(), ascent, &by_ref);
    const float pad = opts.size / 4.0f;
    const float page_w = width + 2.0f * pad;
    const float page_h = height + 2.0f * pad;
    char buf[512];
    std::string s;
    std::snprintf(buf, sizeof(buf),
                  "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"%.3f\" height=\"%.3f\" "
                  "viewBox=\"0 0 %.3f %.3f\">\n",
                  page_w, page_h, page_w, page_h);
    s += buf;
    if (!opts.background.empty()) {
      s += "<rect x=\"0\" y=\"0\" width=\"" + std::to_string(page_w) + "\" height=\"" +
           std::to_string(page_h) + "\" fill=\"" + opts.background + "\"/>\n";
    }
    std::snprintf(buf, sizeof(buf), "<g transform=\"translate(%.3f,%.3f) scale(1,-1)\">\n",
                  pad, pad + ascent);
    s += buf;
    append_svg_shapes(s, shapes);
    s += "</g>\n</svg>\n";
    out.data = std::move(s);
    out.ok = true;
  } catch (const std::exception& e) {
    out.error = e.what();
  }
  return out;
}

bool tex_typeset_label(const std::string& tex, float size_bp, int mode, Label& label,
                       std::string& error) {
  if (!g_tex.inited) {
    error = "MicroTeX engine is not initialized";
    return false;
  }
  try {
    const InputMode input_mode = mode == 1 ? InputMode::mixed
                               : mode == 2 ? InputMode::document
                                           : InputMode::math;
    std::unique_ptr<Render> render(MicroTeX::parse(
        tex, 0.0f, size_bp, size_bp / 3.0f, 0xFF000000u, true,
        OverrideTeXStyle{false, TexStyle::text}, "", "", input_mode));
    if (!render) {
      error = "MicroTeX produced no render for label";
      return false;
    }
    Graphics2D_Recorder recorder;
    render->draw(recorder, 0, 0);
    const float height = static_cast<float>(render->getHeight());
    const float depth = static_cast<float>(render->getDepth());
    const float ascent = height - depth;
    label.tex = tex;
    label.width = static_cast<float>(render->getWidth());
    label.ascent = ascent;
    label.depth = depth;
    label.shapes = records_to_shapes_full(recorder.records(), ascent);
    return true;
  } catch (const std::exception& e) {
    error = e.what();
    return false;
  }
}

}  // namespace micropost
