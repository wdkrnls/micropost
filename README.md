# MicroPost

MicroPost is a small C/C++ library that puts **MetaPost** and **MicroTeX** together
without TeX, without a TeX distribution, and without an external process. It is
built for embedding — in a native program, or in an Emacs dynamic module.

It has three faces, and each is a first-class API entry point:

| Face | Function | What it does |
|------|----------|--------------|
| Classic MetaPost | `micropost_render_metapost` | Runs MetaPost geometry and ships out SVG or PostScript. No TeX involved. |
| MicroTeX | `micropost_render_tex` | Typesets a LaTeX formula, a mixed label, or a document body (with MicroTeX's diagrams and tables) to SVG or PostScript. |
| MicroPost | `micropost_render` | Runs a MetaPost figure and typesets every `btex ... etex` label with MicroTeX, producing one vector SVG or PostScript file. |

All three produce vector output (SVG or PostScript) with text turned into
outlines, so the result needs no fonts, no TeX, and no runtime dependencies.

## Build

Requirements: a C++17 compiler, CMake ≥ 3.16, FreeType, zlib, libpng, Python 3
(at build time, to embed resources). Everything else is vendored under
`third_party/`:

- `third_party/mplib/` — the C output of MetaPost 3.00's `mp.w`, `psout.w`,
  `svgout.w`, etc., plus a small `w2c/config.h` that removes the kpathsea
  dependency. The generated files come from the user's `~/Projects/metapost`
  checkout (MetaPost 3.00, TeX Live 2026).
- `third_party/MicroTeX/` — the user's MicroTeX fork (0.1.0), built as a static
  library.

The easy way is the Makefile, which drives CMake for you:

```sh
make              # configure if needed, then build everything
make test         # build and run the test suite
make examples     # render the examples into build/examples/
make sample       # demo figure -> build/sample.svg
make emacs        # build the Emacs dynamic module
make clean        # remove build/
make help         # list targets and variables
```

Useful variables:

```sh
make BUILD_DIR=build-debug BUILD_TYPE=Debug   # separate debug build
make CMAKE_FLAGS='-DMICROPOST_BUILD_TESTS=OFF'
make JOBS=8
make configure                                # re-run CMake explicitly
```

The Makefile is only a thin wrapper (`cmake --build ...`, `ctest ...`); the
CMake build is still there if you prefer it directly:

```sh
cmake -S . -B build
cmake --build build -j
ctest --test-dir build --output-on-failure
```

This produces `build/libmicropost.a` (position-independent, ready to link into
an executable or a shared object), the `build/micropost-cli` driver, and
optionally `build/micropost-module.so`.

The LaTeX files, the OpenType fonts, and MetaPost's `plain.mp` are compiled
into the library. At first use they are unpacked into
`$XDG_CACHE_HOME/micropost/0.1.0/` (or `~/.cache/micropost/0.1.0/`), so a
binary needs nothing beside the library itself. You can still point the
library at a directory on disk:

```sh
export MICROPOST_RES=/path/to/resources
```

or pass it to `micropost_init(res_dir)`. The directory has this layout:

```
resources/
  tex/        prelude.tex and the .sty files from MicroTeX
  fonts/      lm-math, xits, firamath
  metapost/   plain.mp
```

## Command line

```sh
# MicroTeX formula -> SVG / PostScript
./build/micropost-cli tex '\int_0^1 \frac{x^2}{2}\,dx' formula.svg
./build/micropost-cli tex --format ps '\int_0^1 \frac{x^2}{2}\,dx' formula.ps

# A MicroTeX commutative diagram
./build/micropost-cli tex examples/diagram.tex diagram.svg

# Pure MetaPost (no btex labels)
./build/micropost-cli mp examples/metapost_only.mp only.svg
./build/micropost-cli mp --format ps examples/metapost_only.mp only.ps

# MicroPost: MetaPost geometry + MicroTeX typesetting
./build/micropost-cli figure examples/venn.mp venn.svg
./build/micropost-cli figure --format ps examples/venn.mp venn.ps

# The demo figure straight from the binary
./build/micropost-cli sample --output sample.svg
```

Options:

```
--res DIR            resource directory (default: embedded resources)
--format svg|ps
--size N             TeX: font size in px (default 20)
                     MetaPost: btex label size in pt (default 10)
--width N            TeX: wrap width in px, 0 = unlimited
--mode math|mixed|document
--display            TeX display style
--background COLOR   e.g. '#ffffff'
```

`micropost-cli tex` treats its first argument as a file if the file exists and
as LaTeX source otherwise, so formulas can be passed directly in the shell.

## C API

`include/micropost.h` is plain C, suitable for FFI or a dynamic module:

```c
#include "micropost.h"

if (!micropost_init(NULL)) {
  fprintf(stderr, "%s\n", micropost_last_error());
  return 1;
}

char *svg = NULL;
size_t len = 0;
if (micropost_render(
      "beginfig(1); draw (0,0)--(2cm,0);"
      "label.top(btex $x^2$ etex, (1cm,0)); endfig; end;",
      MICROPOST_SVG, NULL, &svg, &len)) {
  fwrite(svg, 1, len, stdout);
  micropost_free(svg);
} else {
  fprintf(stderr, "%s\n", micropost_last_error());
}
micropost_shutdown();
```

- `micropost_init(res_dir)` — `NULL` uses `MICROPOST_RES` or embedded resources.
- `micropost_render_tex(tex, format, options, &data, &len)`
- `micropost_render_metapost(source, format, options, &data, &len)`
- `micropost_render(source, format, options, &data, &len)` — the combined feature
- `micropost_free(data)`, `micropost_last_error()`, `micropost_version()`

`micropost_options` is zero-initializable; zero fields mean defaults. The
library is re-entrant after `micropost_shutdown()` + `micropost_init()`, and
calls are serialized internally, so one process can use it from several
threads (the engine itself is global).

### Emacs dynamic module starter

`emacs/micropost-module.c` is a small, working dynamic module that exposes:

```elisp
(micropost-version)
(micropost-render INPUT KIND &optional FORMAT SIZE)
```

where `KIND` is `"tex"`, `"mp"` or `"figure"`, and `FORMAT` is `"svg"`
(default) or `"ps"`. Build and load it with:

```sh
make emacs
MICROPOST_MODULE=$PWD/build/micropost-module.so \
  emacs --batch -Q -l emacs/micropost.el \
  --eval '(message "%s" (substring (micropost-render "x^2+1" "tex") 0 60))'
```

See `emacs/README.md` for the details; the Elisp wrapper is intentionally
tiny so the real Emacs package can grow on top of it.

## How the combination works

The pieces are ordinary C/C++ libraries:

1. **MetaPost** (`mplib`) is embedded through its documented library API:
   `mp_options()`, `mp_initialize()`, `mp_execute()`, `mp_rundata()`,
   `mp_finish()`. The instance is created with `noninteractive = 1`,
   `extensions = 1`, `ini_version = 0`, `mem_name = "plain"` and a `find_file`
   callback that resolves `plain.mp` from the resource directory. MetaPost
   parses and executes the figure, and `mp_run_data.edges` yields the picture
   as exported fill/stroke/clip objects.

2. **MicroTeX** is driven exactly like its own SVG example: the LaTeX prelude
   and packages are handed to the engine, the math font is read from its
   OpenType MATH table with FreeType, and a `Graphics2D_Recorder` records every
   drawing operation. Text inside `\text{}` is laid out by FreeType and turned
   into outlines too. A `PlatformFactory` implementing `TextLayout` with
   FreeType is installed once (`tex_engine.cpp`).

3. **The bridge** is MetaPost's `make_text` callback. When MetaPost sees
   `btex ... etex` (with `extensions = 1` the source is passed to the
   callback instead of an external `makempx`), MicroPost:

   - typesets the LaTeX with MicroTeX at the label size (10 pt by default, in
     MetaPost's `bp` units, i.e. `10 * 72 / 72.27`),
   - keeps the resulting vector shapes and the label's width/ascent/depth,
   - returns a MetaPost picture expression that is an invisible placeholder
     polygon exactly the size of the typeset label, carrying a
     `withprescript "MICROPOST-LABEL:<id>"` marker.

   MetaPost's own `label`, `label.top`, `label.bot`, `label.rt`, `scaled`,
   `rotated`, `dotlabel`, `clip`, and so on therefore position and transform
   the placeholder correctly. MicroPost's exporter recognizes the placeholder
   in the edge list, recovers the affine transform from its five corners
   (which also handles rotation and scaling), skips the placeholder, and emits
   the recorded MicroTeX shapes at that transform. The result is one vector
   graphic with no embedded fonts and no TeX.

4. **Exporters** are MicroPost's own SVG and PostScript writers over the same
   recorded shape list (`src/shapes.cpp`). MetaPost fills, strokes, pens
   (including elliptical pens via a pen-matrix group), dashes, joins/caps,
   colors (RGB/grey/CMYK), and clipping are handled; MicroTeX paths, rules,
   lines, and rounded rectangles are handled. This is why labels can be
   replaced cleanly instead of being patched after rendering.

## Layout

```
Makefile                 make front end over the CMake build
CMakeLists.txt           the build itself
include/micropost.h      public C API
src/micropost.cpp        lifecycle, resource extraction, C API
src/tex_engine.{h,cpp}   MicroTeX init + platform/fonts + records -> shapes
src/mplib_engine.{h,cpp} mplib lifecycle, make_text bridge, edge objects -> SVG/PS
src/shapes.{h,cpp}       shape model and SVG/PostScript writers
tools/micropost-cli.cpp  command line driver
tools/embed_resources.py build-time resource embedder
emacs/                   starter dynamic module and Elisp wrapper
examples/                metapost_only.mp, venn.mp, formula.tex, diagram.tex
tests/                   C API test and CLI smoke tests
third_party/mplib/       generated MetaPost 3.00 C sources + minimal config
third_party/MicroTeX/    MicroTeX fork (static library)
resources/               embedded TeX files, fonts, plain.mp
```

## What works now, and what does not

Working and covered by the tests:

- Pure MetaPost geometry: fills, strokes, colors, curved and straight paths,
  circular/elliptical pens, dashes, lines, clips, multiple figures.
- MicroTeX: math, mixed and document modes, matrices, `tikz-cd` diagrams,
  `\text{}` with FreeType outlines, SVG and PS.
- MicroPost: `btex ... etex` labels in math mode, `\text{}` inside them,
  `label` positions/sides, `scaled`, `rotated`, `dotlabel`, colored/shaded
  figures, SVG and PS (rasterisable with `rsvg-convert` and Ghostscript).

Known limits, deliberately left for the next step:

- Plain MetaPost string labels such as `label("hello", z)` need a TFM file
  and are not measured by MicroPost. Use `label(btex \text{hello} etex, z)`
  or `label(btex $x^2$ etex, z)` instead. (The same applies to `infont` and
  MetaPost `glyph`/TFM operations.)
- `verbatimtex ... etex` blocks are ignored, since MicroTeX has no preamble.
- MetaPost specials (`withprescript`, `special`) are not passed through to the
  output; the 3D/HTML/PS-specific special extensions are out of scope.
- PDF and PNG are not emitted directly; SVG and PostScript are. (The bundled
  mplib still has its own PS/SVG backends compiled because `mp.c` references
  them at link time, but MicroPost uses its own exporters.)
- MetaPost text nodes (`mp_text_code`) and MicroTeX images/marks
  (`\includegraphics`, `\mark`) are not rendered.
- The MicroTeX engine is process-global; calls are serialized by a mutex.

The natural next steps are an Emacs package that builds on the starter module
(rendering into SVG images in buffers, previews, Org integration) and, if
wanted, embedding fonts directly into the library rather than extracting them
to a cache directory.

## Licences

MicroPost's own code is a thin integration layer. The vendored engines keep
their licences: MicroTeX is MIT (`third_party/MicroTeX/LICENSE`); the MetaPost
sources and generated C are public domain / LGPL as described in
`third_party/mplib/COPYING` and `COPYING.LESSER`. The fonts and LaTeX files in
`resources/` come from MicroTeX's `res/` directory with their respective
licences.
