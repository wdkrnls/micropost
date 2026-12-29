#include "micropost.h"

#include <cstdlib>
#include <cstring>
#include <filesystem>
#include <fstream>
#include <mutex>
#include <string>

#ifdef _WIN32
#include <process.h>
#define micropost_getpid _getpid
#else
#include <unistd.h>
#define micropost_getpid getpid
#endif

#include "mplib_engine.h"
#include "tex_engine.h"

#ifndef MICROPOST_RESOURCE_DIR
#define MICROPOST_RESOURCE_DIR "resources"
#endif

namespace micropost {
std::string g_resource_dir;

struct EmbeddedFile {
  const char* path;
  const unsigned char* data;
  std::size_t size;
};
extern const EmbeddedFile g_embedded_files[];
extern const std::size_t g_embedded_file_count;

namespace {
bool g_inited = false;
std::string g_init_error;

// Unpack the resource files compiled into the library into a per-user cache
// directory and return its path.
bool extract_embedded(std::string& out_dir, std::string& error) {
  namespace fs = std::filesystem;
  if (g_embedded_file_count == 0) {
    error = "no embedded resources";
    return false;
  }
  fs::path base;
  const char* xdg = std::getenv("XDG_CACHE_HOME");
  const char* home = std::getenv("HOME");
  if (xdg != nullptr && *xdg != '\0') {
    base = fs::path(xdg) / "micropost" / micropost_version();
  } else if (home != nullptr && *home != '\0') {
    base = fs::path(home) / ".cache" / "micropost" / micropost_version();
  } else {
    base = fs::temp_directory_path() / ("micropost-" + std::to_string(micropost_getpid()));
  }
  std::error_code ec;
  fs::create_directories(base, ec);
  if (!fs::is_directory(base, ec)) {
    error = "cannot create resource cache at " + base.string();
    return false;
  }
  for (std::size_t i = 0; i < g_embedded_file_count; i++) {
    const EmbeddedFile& f = g_embedded_files[i];
    const fs::path target = base / f.path;
    fs::create_directories(target.parent_path(), ec);
    if (fs::exists(target, ec) && fs::is_regular_file(target, ec) &&
        fs::file_size(target, ec) == f.size) {
      continue;
    }
    fs::path tmp = target;
    tmp += ".tmp";
    {
      std::ofstream os(tmp, std::ios::binary | std::ios::trunc);
      os.write(reinterpret_cast<const char*>(f.data), static_cast<std::streamsize>(f.size));
      if (!os) {
        error = "cannot write resource " + target.string();
        return false;
      }
    }
    fs::rename(tmp, target, ec);
    if (ec) {
      std::error_code ec2;
      fs::remove(target, ec2);
      ec.clear();
      fs::rename(tmp, target, ec);
      if (ec) {
        error = "cannot install resource " + target.string();
        return false;
      }
    }
  }
  out_dir = base.string();
  return true;
}
}  // namespace
}  // namespace micropost

namespace {
std::mutex g_mutex;
thread_local std::string g_last_error;
}

using namespace micropost;

extern "C" {

const char* micropost_version(void) { return "0.1.0"; }

const char* micropost_last_error(void) { return g_last_error.c_str(); }

int micropost_init(const char* res_dir) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (g_inited) return 1;
  std::string dir;
  if (res_dir != nullptr && *res_dir != '\0') {
    dir = res_dir;
  } else if (const char* env = std::getenv("MICROPOST_RES")) {
    if (*env != '\0') dir = env;
  }
  if (dir.empty()) {
    std::string err;
    if (!extract_embedded(dir, err)) {
      // Fall back to the resource directory recorded at build time.
      std::error_code ec;
      if (std::filesystem::exists(std::string(MICROPOST_RESOURCE_DIR) + "/tex/prelude.tex", ec)) {
        dir = MICROPOST_RESOURCE_DIR;
      } else {
        g_last_error = "resources: " + err;
        g_init_error = g_last_error;
        return 0;
      }
    }
  }
  while (dir.size() > 1 && dir.back() == '/') dir.pop_back();
  g_resource_dir = dir;

  std::string err;
  if (!tex_init(dir, err)) {
    g_last_error = "MicroTeX: " + err;
    g_init_error = g_last_error;
    return 0;
  }
  if (!mplib_init(dir, err)) {
    tex_shutdown();
    g_last_error = "MetaPost: " + err;
    g_init_error = g_last_error;
    return 0;
  }
  g_inited = true;
  return 1;
}

void micropost_shutdown(void) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (!g_inited) return;
  tex_shutdown();
  mplib_shutdown();
  g_inited = false;
}

int micropost_render_tex(const char* tex, micropost_format format,
                         const micropost_options* options,
                         char** out_data, size_t* out_len) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (out_data) *out_data = nullptr;
  if (out_len) *out_len = 0;
  if (!g_inited) {
    g_last_error = "library is not initialized";
    return 0;
  }
  if (tex == nullptr || out_data == nullptr || out_len == nullptr) {
    g_last_error = "invalid argument";
    return 0;
  }
  TexRenderOptions to;
  to.size = (options && options->font_size > 0) ? options->font_size : 20.0f;
  to.width = options ? options->width : 0.0f;
  to.mode = options ? options->mode : 0;
  to.display = options && options->display != 0;
  if (options && options->background) to.background = options->background;
  TexOutcome r = tex_render_standalone(tex, format == MICROPOST_PS, to);
  if (!r.ok) {
    g_last_error = r.error;
    return 0;
  }
  char* buf = static_cast<char*>(std::malloc(r.data.size() + 1));
  if (buf == nullptr) {
    g_last_error = "out of memory";
    return 0;
  }
  std::memcpy(buf, r.data.c_str(), r.data.size() + 1);
  *out_data = buf;
  *out_len = r.data.size();
  return 1;
}

int micropost_render_metapost(const char* source, micropost_format format,
                              const micropost_options* options,
                              char** out_data, size_t* out_len) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (out_data) *out_data = nullptr;
  if (out_len) *out_len = 0;
  if (!g_inited) {
    g_last_error = "library is not initialized";
    return 0;
  }
  if (source == nullptr || out_data == nullptr || out_len == nullptr) {
    g_last_error = "invalid argument";
    return 0;
  }
  MpRenderOptions mo;
  if (options && options->font_size > 0) mo.label_size_pt = options->font_size;
  if (options && options->background) mo.background = options->background;
  MpOutcome r = mplib_render(source, format == MICROPOST_PS, mo);
  if (!r.ok) {
    g_last_error = r.error;
    return 0;
  }
  char* buf = static_cast<char*>(std::malloc(r.data.size() + 1));
  if (buf == nullptr) {
    g_last_error = "out of memory";
    return 0;
  }
  std::memcpy(buf, r.data.c_str(), r.data.size() + 1);
  *out_data = buf;
  *out_len = r.data.size();
  return 1;
}

int micropost_render(const char* source, micropost_format format,
                     const micropost_options* options,
                     char** out_data, size_t* out_len) {
  return micropost_render_metapost(source, format, options, out_data, out_len);
}

int micropost_render_line(const char* tex,
                          const char* setup_metapost,
                          const micropost_inline_figure* figures,
                          size_t figure_count,
                          micropost_format format,
                          const micropost_options* options,
                          char** out_data, size_t* out_len) {
  std::lock_guard<std::mutex> lock(g_mutex);
  if (out_data) *out_data = nullptr;
  if (out_len) *out_len = 0;
  if (!g_inited) {
    g_last_error = "library is not initialized";
    return 0;
  }
  if (tex == nullptr || out_data == nullptr || out_len == nullptr) {
    g_last_error = "invalid argument";
    return 0;
  }
  if (format != MICROPOST_SVG) {
    g_last_error = "micropost_render_line currently supports SVG output only";
    return 0;
  }
  if (figures == nullptr && figure_count > 0) {
    g_last_error = "invalid inline figure list";
    return 0;
  }
  std::vector<InlineImageDef> images;
  images.reserve(figure_count);
  const std::string setup = setup_metapost != nullptr ? setup_metapost : "";
  for (size_t i = 0; i < figure_count; i++) {
    const micropost_inline_figure& f = figures[i];
    if (f.name == nullptr || *f.name == '\0' || f.metapost == nullptr) {
      g_last_error = "inline figure needs a name and MetaPost code";
      return 0;
    }
    const MpInlineResult r = mplib_render_inline_figure(setup, f.metapost, 10.0f);
    if (!r.ok) {
      g_last_error = std::string("inline figure '") + f.name + "': " + r.error;
      return 0;
    }
    InlineImageDef def;
    def.name = f.name;
    def.svg_inner = r.svg_inner;
    def.natural_w = static_cast<float>(r.width);
    def.natural_h = static_cast<float>(r.height);
    def.scale = f.scale > 0.0f ? f.scale : 1.0f;
    images.push_back(std::move(def));
  }
  TexRenderOptions to;
  to.size = (options && options->font_size > 0) ? options->font_size : 20.0f;
  to.width = options ? options->width : 0.0f;
  to.mode = 1;
  to.display = false;
  if (options && options->background) to.background = options->background;
  TexOutcome r = tex_render_line(tex, false, to, images);
  if (!r.ok) {
    g_last_error = r.error;
    return 0;
  }
  char* buf = static_cast<char*>(std::malloc(r.data.size() + 1));
  if (buf == nullptr) {
    g_last_error = "out of memory";
    return 0;
  }
  std::memcpy(buf, r.data.c_str(), r.data.size() + 1);
  *out_data = buf;
  *out_len = r.data.size();
  return 1;
}

void micropost_free(void* data) { std::free(data); }

}  // extern "C"
