// micropost-cli: a thin command-line front end to libmicropost.
//
//   micropost-cli tex   [options] "LATEX"            out.svg|out.ps
//   micropost-cli mp    [options] input.mp           out.svg|out.ps
//   micropost-cli figure [options] input.mp          out.svg|out.ps
//   micropost-cli sample                             list built-in examples
//
// Options: --res DIR  --format svg|ps  --size N  --width N
//          --mode math|mixed|document  --display  --background COLOR
//          --output FILE (with --sample)

#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <fstream>
#include <iostream>
#include <sstream>
#include <string>
#include <vector>

#include "micropost.h"

namespace {

const char* kSampleFigure = R"MP(
% A MicroPost figure: MetaPost geometry with MicroTeX labels.
prologues := 0;
beginfig(1);
  u := 1cm;
  pair A, B, C;
  A := (0, 0); B := (4u, 0); C := (2u, 3u);
  draw A--B--C--cycle withpen pencircle scaled 1.2bp withcolor (0.15, 0.3, 0.65);
  fill A--B--C--cycle withcolor (0.88, 0.92, 1.0);
  draw A--B--C--cycle withpen pencircle scaled 1.2bp withcolor (0.15, 0.3, 0.65);
  dotlabel.bot(btex $A=(0,0)$ etex, A);
  dotlabel.bot(btex $B=(4,0)$ etex, B);
  dotlabel.top(btex $C=(2,3)$ etex, C);
  label(btex $x^2+y^2=r^2$ etex, (2u, 1.1u));
endfig;
end;
)MP";

const char* kSampleFormula = R"TEX(\int_{-\infty}^{\infty} e^{-x^2}\,dx = \sqrt{\pi})TEX";

std::string readFile(const std::string& path) {
  if (path == "-") {
    std::ostringstream ss;
    ss << std::cin.rdbuf();
    return ss.str();
  }
  std::ifstream in(path, std::ios::binary);
  std::ostringstream ss;
  ss << in.rdbuf();
  return ss.str();
}

bool writeFile(const std::string& path, const std::string& data) {
  if (path == "-") {
    std::cout << data;
    return true;
  }
  std::ofstream out(path, std::ios::binary);
  out << data;
  return static_cast<bool>(out);
}

int usage() {
  std::fprintf(stderr,
    "usage: micropost-cli <tex|mp|figure> [options] INPUT OUT.{svg,ps}\n"
    "       micropost-cli sample [--output FILE]\n"
    "options: --res DIR  --format svg|ps  --size N  --width N\n"
    "         --mode math|mixed|document  --display  --background COLOR\n");
  return 2;
}

}  // namespace

int main(int argc, char** argv) {
  if (argc < 2) return usage();
  std::string command = argv[1];
  if (command == "-h" || command == "--help" || command == "help") return usage();

  std::string res, format = "svg", mode = "math", background, output;
  float size = 0, width = 0;
  bool display = false;
  std::vector<std::string> positional;

  for (int i = 2; i < argc; i++) {
    std::string a = argv[i];
    auto next = [&]() -> std::string {
      if (i + 1 >= argc) { std::fprintf(stderr, "micropost-cli: %s needs a value\n", a.c_str()); std::exit(2); }
      return argv[++i];
    };
    if (a == "--res") res = next();
    else if (a == "--format") format = next();
    else if (a == "--size") size = std::strtof(next().c_str(), nullptr);
    else if (a == "--width") width = std::strtof(next().c_str(), nullptr);
    else if (a == "--mode") mode = next();
    else if (a == "--background") background = next();
    else if (a == "--display") display = true;
    else if (a == "--output") output = next();
    else if (a == "--help" || a == "-h") return usage();
    else positional.push_back(a);
  }

  if (!micropost_init(res.empty() ? nullptr : res.c_str())) {
    std::fprintf(stderr, "micropost-cli: %s\n", micropost_last_error());
    return 1;
  }

  micropost_options opts;
  std::memset(&opts, 0, sizeof(opts));
  opts.font_size = size;
  opts.width = width;
  opts.mode = mode == "mixed" ? MICROPOST_MIXED : mode == "document" ? MICROPOST_DOCUMENT : MICROPOST_MATH;
  opts.display = display ? 1 : 0;
  opts.background = background.empty() ? nullptr : background.c_str();
  const micropost_format fmt = format == "ps" ? MICROPOST_PS : MICROPOST_SVG;

  int rc = 0;
  if (command == "sample") {
    std::string mp = kSampleFigure;
    char* data = nullptr; size_t len = 0;
    if (!micropost_render(mp.c_str(), MICROPOST_SVG, &opts, &data, &len)) {
      std::fprintf(stderr, "micropost-cli: %s\n", micropost_last_error());
      rc = 1;
    } else {
      const std::string target = output.empty() ? "sample.svg" : output;
      if (!writeFile(target, std::string(data, len))) rc = 1;
      else std::fprintf(stderr, "wrote %s (%zu bytes)\n", target.c_str(), len);
      micropost_free(data);
    }
    micropost_shutdown();
    return rc;
  }

  if (positional.size() != 2) return usage();
  const std::string input = positional[0];
  const std::string outpath = positional[1];
  std::string source;
  if (input == "-") {
    source = readFile(input);
  } else {
    std::ifstream check(input, std::ios::binary);
    if (check) {
      std::ostringstream ss;
      ss << check.rdbuf();
      source = ss.str();
    } else if (command == "tex") {
      // A convenience for formulas on the command line: "tex" accepts the
      // LaTeX source itself when the first argument is not a file.
      source = input;
    } else {
      std::fprintf(stderr, "micropost-cli: cannot read %s\n", input.c_str());
      micropost_shutdown();
      return 1;
    }
  }

  char* data = nullptr; size_t len = 0;
  bool ok = false;
  if (command == "tex") ok = micropost_render_tex(source.c_str(), fmt, &opts, &data, &len);
  else if (command == "mp" || command == "figure") ok = micropost_render(source.c_str(), fmt, &opts, &data, &len);
  else { micropost_shutdown(); return usage(); }

  if (!ok) {
    std::fprintf(stderr, "micropost-cli: %s\n", micropost_last_error());
    rc = 1;
  } else {
    if (!writeFile(outpath, std::string(data, len))) {
      std::fprintf(stderr, "micropost-cli: cannot write %s\n", outpath.c_str());
      rc = 1;
    }
    micropost_free(data);
  }
  micropost_shutdown();
  return rc;
}
