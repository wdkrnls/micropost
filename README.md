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

Requirements (build time): a C++17 compiler, CMake ≥ 3.16, FreeType, zlib,
libpng. Everything else is vendored under `third_party/`:

## Install as an Emacs package

```sh
make dist                       # -> micropost-0.1.0.tar
```

Then install `micropost-0.1.0.tar` with `M-x package-install-file` in
Emacs.  The tarball contains `micropost.el`, `micropost-pkg.el`, the module
source, the CMake project and a package-local `Makefile`; the dynamic module
is compiled automatically on first use and its output appears in the
`*micropost-build*` buffer if the build fails.

For a Guix-shell environment:

```sh
guix shell -m guix.scm          # cmake, compiler, freetype, zlib, libpng, emacs
make dist
```

`guix.scm` is a development/install manifest; `make package-test` installs the
tarball into a clean temporary Emacs, builds the module on first use and runs
a render/preview smoke test.  `make install` is also available for a plain
site-lisp install under `$(PREFIX)`.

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
make examples     # render the basic examples into build/examples/
make geom2d       # render all mp-geom2d examples into build/examples/mp-geom2d/
make geom2d-test  # run all mp-geom2d examples as a test
make mcf2graph    # render all mcf2graph examples into build/examples/mcf2graph/
make mcf2graph-test  # run all mcf2graph examples as a test
make makecirc     # render all makecirc examples into build/examples/makecirc/
make makecirc-test   # run all makecirc examples as a test
make mpchess      # render all mpchess examples into build/examples/mpchess/
make mpchess-test # run all mpchess examples as a test
make gaussian     # render Gaussian scatter/histograms, PCA circles and tiled heatmaps
make gaussian-test   # run the Gaussian figure tests
make byrne        # render byrne.mp figures and inline referential lines
make byrne-test   # run the byrne figure/inline tests
make automata     # render automata.mp finite-state-machine examples
make automata-test   # run the automata examples as a test
make figures      # render ALL example figures (195 SVG/PS files) into build/examples/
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

## Curated MetaPost libraries

### mp-geom2d 1.4

`mp-geom2d` (flat geometry with MetaPost) is adapted and embedded, so
`input geom2d;` works out of the box with no external files. Its macros are in
`resources/metapost/geom2d*.mp`; the changes are documented in
`resources/metapost/README.geom2d.md` and summarised here:

- `geom2d.mp` no longer loads `latexmp` under MicroPost. The automatically
  loaded MicroPost prelude (`resources/metapost/micropost.mp`) provides
  `textext(s)` and `TEX(s)` through MetaPost's `maketext` primitive; MicroTeX
  typesets them in mixed prose+math mode (`"Plain words $x^2$"` works).
- `gddAlphaFill` / `colorieAvecTransparence` use a
  `withprescript "MICROPOST-ALPHA:<a>"` marker, which the SVG exporter turns
  into true opacity (`fill-opacity`) instead of the slow classic
  pseudo-transparency.
- Each subfile has a re-input guard, so examples that input `geom2d-lbl` and
  friends a second time still run.
- The standard MetaPost base files needed by `graph` (`graph.mp`, `marith.mp`,
  ...) and the two `K001` data files are embedded too.
- The three upstream examples with call-site typos are fixed in the curated
  copies; see `examples/mp-geom2d/README.md`.

There are **73 working examples** under `examples/mp-geom2d/` (all 72 figure
examples from the upstream `exemples/` directory plus
`micropost-showcase.mp`, which combines transparent geometry with MicroTeX
prose+math labels). Render them with:

```sh
make geom2d                        # -> build/examples/mp-geom2d/**/*.svg
./build/micropost-cli figure examples/mp-geom2d/triangles/apollonius.mp out.svg
```

`make geom2d-test` (also run by `ctest -R geom2d`) renders all of them and
verifies that every result is well-formed SVG with drawing content. The same
examples work through the Emacs module unchanged:

```elisp
(micropost-render (with-temp-buffer
                    (insert-file-contents "examples/mp-geom2d/coloriage/coloriage.mp")
                    (buffer-string))
                  "figure" "svg")
```

Those working examples include circles, conics, function and polar curves,
cubics, polygons, vector arithmetic, coordinate frames, triangles,
transformations and the Pythagorean tree.

### mcf2graph 5.34

`mcf2graph` (molecular structures from Molecular Coding Format) is adapted and
embedded: `mcf2graph.mp`, `main_lib.mcf` (602 molecules in 13 categories) and
`template_lib.mcf` are in `resources/metapost/`. `input mcf2graph;` and
`loadm(...)` work with no external files. The adaptations are documented in
`resources/metapost/README.mcf2graph.md`:

- A MetaPost tokenisation fix in `loadm()` (`file_input := $ & ".mcf"`) makes
  filename-style calls such as `loadm("template_lib")` work.
- Plain MetaPost string labels (`label("...")`) are routed through MicroTeX:
  the prelude replaces plain's `thelabel` so its `infont`/TFM lookup becomes
  `textext(s) scaled defaultscale` (mixed prose+math mode). This makes
  mcf2graph's template/ext annotations work without any TeX font files, and
  also fixes plain `label("hello", z)` for ordinary MicroPost figures.
- mplib runs with `halt_on_error = 1`, so malformed input is reported instead
  of entering an error-recovery loop.
- MetaPost's per-figure shipout is captured into MicroPost's output: a single
  `beginfigm ... endfigm` gives one SVG/PS, while `allm` gives a vertical
  contact sheet in SVG (one page per molecule in PS). Upstream
  `outputtemplate`-named individual files, MOL and text-report outputs
  (`write`) are not emitted.

There are **44 curated example files** under `examples/mcf2graph/`:

- 27 individual molecules (amino acids, aromatics, sugars, caffeine,
  cholesterol, paclitaxel, antibiotics, PFOA, DDT, pigments, toxins, ...)
- 14 category/template sheets rendering **602 molecules** in total (599
  main-library entries + 3 template molecules)
- 2 annotated syntax examples from the manual (arrows, edge labels)
- `showcase/micropost-benzene.mp` — an mcf2graph ring with MicroTeX prose+math
  `textext()` labels

```sh
make mcf2graph       # -> build/examples/mcf2graph/**/*.svg
./build/micropost-cli figure examples/mcf2graph/molecules/benzene.mp out.svg
./build/micropost-cli figure examples/mcf2graph/galleries/amino-acids.mp out.svg
```

`make mcf2graph-test` (also `ctest -R mcf2graph`) renders and validates all 44
files.

### makecirc 1.1

`makecirc` (electrical circuit diagrams) is adapted and embedded:
`makecirc.mp` is unmodified, while JL Diaz's `latex.mp` is replaced by a
MicroPost compatibility shim (`resources/metapost/latex.mp`) with the same API
(`LaTeXsetup`, `NumPic`, `LaTeXPic[]`, `initlatex()`, `latex()`):

- `latex(string)` now calls `textext(string)`, so all makecirc labels
  (including rotated component labels, values like `220 V`, `$V_1$`,
  `\textsf{M}`) are typeset by MicroTeX in mixed prose+math mode;
- no `.mpt` auxiliary file, no second MetaPost run and no external LaTeX are
  needed; `initlatex(...)` is accepted and ignored;
- `\ohm`, `\kohm` and `\modarg` (normally injected through makecirc's
  `LaTeXsetup` preamble) are provided in MicroTeX's prelude. `\ohm` already
  exists in MicroTeX; `\kohm` and `\modarg{A}{B}` are added there.

There are **19 curated examples** under `examples/makecirc/`: the 17 circuits
of upstream `ejemplos.mp` split into individual figures (RC, RL, RLC,
transformer/rectifier, diode bridge, two-mesh networks, rheostat/meter
circuits, PNP transistor, three-phase inductors, ...), the manual's annotated
transformer figure, and `19-micropost-showcase.mp` with MicroTeX formula
captions and `\kohm`/`\modarg` labels.

```sh
make makecirc       # -> build/examples/makecirc/**/*.svg
./build/micropost-cli figure examples/makecirc/01-rc-circuit.mp out.svg
./build/micropost-cli figure --format ps examples/makecirc/06-transformer-rectifier.mp out.ps
```

`make makecirc-test` (also `ctest -R makecirc`) renders and validates all 19,
and `resources/metapost/README.makecirc.md` records the details.

### mpchess 0.9

`mpchess` (chessboards, pieces, FEN/PGN positions, annotations) is adapted and
embedded together with its two upstream dependencies, `fiziko.mp` 0.3.0 and
`hatching.mp` 0.11 (both fetched from CTAN; licences included in
`resources/metapost/`). The changes are documented in
`resources/metapost/README.mpchess.md`:

- `mpchess.mp` skips `latexmp` under MicroPost (the prelude provides
  `textext`/`TEX`), so player names and comments are MicroTeX labels.
- Board coordinate letters/ranks used `draw ... infont _coords_font`; the
  eight occurrences now use `draw textext(...)`. `set_coordinates_font()` is
  accepted but ignored (MicroTeX typesets the characters).
- The exporter now applies MetaPost's `draw <picture> withcolor c` to label
  placeholders: non-black colours recolour the MicroTeX shapes. This makes
  coordinates take their square-contrast colours and player names appear white
  on the black bars (and fixes coloured labels everywhere, e.g. mcf2graph's
  red atom annotations).
- A `set_board_style` alias keeps older examples working.
- All piece sets (`mpchess`, `cburnett`, `skak`) are vector paths; no TTF/TFM
  font file is needed. Themes include Blue/Green/Brown/PinkPyramidalLichess,
  `Wood` and `Classical` (via `hatching.mp`), `Dotted` and `Colored`.

There are **22 curated examples** under `examples/mpchess/`: empty board,
start position, several FEN positions (Sicilian, Italian Game, endgame,
tactics), PGN positions in white/black view, all board themes, cburnett/skak
piece sets, players on the side, arrows/marks/possible moves/comments/main
lines, a skak piece sheet, and `22-micropost-showcase.mp` — a Ruy Lopez board
with a MicroTeX caption, arrow and circled bishop.

```sh
make mpchess       # -> build/examples/mpchess/**/*.svg
./build/micropost-cli figure examples/mpchess/02-start-position.mp board.svg
./build/micropost-cli figure --format ps examples/mpchess/22-micropost-showcase.mp out.ps
```

`make mpchess-test` (also `ctest -R mpchess`) renders and validates all 22.

### Gaussian data figures: histograms, PCA circles and tiled heatmaps

`examples/gaussian/` contains a self-contained plain-MetaPost data-plotting
and PCA example (no external data files, no R):

- `gaussian.mp` generates 100 deterministic points from a bivariate normal
  distribution (mean 0, standard deviation 1, correlation 0.5, fixed
  `randomseed`, Box–Muller), bins x and y into 12 shared bins, and provides
  `draw_gaussian_scatter`, `draw_gaussian_marginals` and
  `draw_gaussian_joint`;
- `scatter.mp`, `histograms.mp`, `joint.mp` draw the bare scatterplot, the x
  and y marginal histograms side by side, and the scatterplot with marginals;
- `statplots.mp` provides a small plain-MetaPost statistical toolkit:
  `sp_pca` (standardize columns, correlation matrix, Jacobi eigen-
  decomposition, variable–PC correlations/loadings and PC scores),
  `sp_heatmap` (rectangular tiled heatmap with numeric values in every cell,
  row/column labels, title and colorbar), `sp_correlation_circle` (unit
  circle with radial arrows to variable loadings) and formatting helpers;
- `pca2d.mp`, `pca-2d-circle.mp`, `pca-2d-heatmap.mp` compute the 2-column
  PCA of the 100-point Gaussian and draw its correlation circle (x and y
  vectors, PC1/PC2 variance percentages) and its variables-vs-PCs correlation
  heatmap;
- `gaussian8.mp` generates a deterministic 10-observation × 8-variable
  Gaussian dataset (two correlated blocks: V1..V4 pairwise r=0.7, V5..V8
  pairwise r=0.45) and computes its correlation-matrix PCA;
- `pca-8d-circle.mp` draws the 8-variable correlation circle;
- `pca-8d-individuals-heatmap.mp` draws the 10 individuals × 8 standardized
  variables z-score heatmap (one row per individual);
- `pca-8d-variables-heatmap.mp` draws the 8 original variables × 8 synthetic
  principal components correlation heatmap.

Heatmap cells use a diverging, colorblind-safe Okabe–Ito color scale:
**blue** (`#0072B2`) at the low end, **light neutral grey** (`#F2F2F2`) in
the middle, **vermillion/orange** (`#D55E00`) at the high end. The numeric
value is printed in each cell with adaptive contrast (dark text on light
cells, white on dark cells), and a 41-swatch colorbar shows the scale.
Scales are centered at zero (`-max|value|` to `+max|value|`), so average/zero
values are neutral grey and extremes are saturated blue or orange.

```sh
make gaussian        # -> 8 SVGs in build/examples/gaussian/
make gaussian-test   # also ctest -R gaussian

# directly (drivers input the local .mp files, so run from the directory)
cd examples/gaussian
../../build/micropost-cli figure pca-8d-variables-heatmap.mp ../../build/examples/gaussian/pca-8d-variables-heatmap.svg
```

The tests verify all eight SVGs parse, that the scatter and joint figures
contain exactly 100 plotted points and no points appear in the histogram
figure, that bars are present, that the correlation circles contain the
expected coloured variable arrows (2 and 8), that heatmaps contain the
expected cell tiles, numeric labels and blue/orange endpoints, and that
output is deterministic across runs. `examples/gaussian/README.md`
has the details.

### byrne.mp figures and inline referential lines

Sergey Slyusarev's `byrne.mp` 0.2.5 (Oliver Byrne-style coloured geometry,
GPLv3+) is embedded in `resources/metapost/byrne.mp`. Two capabilities are
demonstrated under `examples/byrne/`:

**Individual figures as SVG.** `examples/byrne/figures/` has 11 standalone
figures extracted/adapted from `byrne-euclid` (right triangle, angle/circle/
surface definitions, quadrilateral, Book I Propositions 1, 2, 5, 6 figures,
circle/diameter, two-circle construction). They use `input byrne;` with a
byrne.sty-style main-picture wrapper and render with the normal CLI:

```sh
./build/micropost-cli figure examples/byrne/figures/06-prop-I-1-equilateral.mp out.svg
```

`byrne.mp` was minimally adapted: its point-label renderer uses MicroTeX
`textext()` with a `\pointlabel` helper (defined in the MicroTeX prelude)
when `mpcompat_version` is present, instead of metafun/TEX files.

**Inline referential figures in one line.** A new C API entry point and CLI
mode splice small MetaPost figures into a mixed prose/math line:

```c
int micropost_render_line(const char* tex,
                          const char* setup_metapost,
                          const micropost_inline_figure* figures,
                          size_t figure_count,
                          micropost_format format,
                          const micropost_options* options,
                          char** out_data, size_t* out_len);
```

A figure's `metapost` snippet is rendered in the state defined by
`setup_metapost` (e.g. the byrne main figure with its points/lines/angles and
synonyms). In `tex` (MicroTeX mixed mode), `\mpfig{NAME}` references it; the
reference becomes `\vcenter{\gmgraphics{ID}{width}{height}}`, so MicroTeX
reserves a box of the right size on the math axis. The later SVG writer
replaces the image record with the snippet's vector SVG (scaled, clip IDs made
unique). For example, the triangle line:

```tex
In $\mpfig{AB} + \mpfig{AC}$ the angle $\mpfig{A}$ is a right angle; therefore $\mpfig{AB}^2+\mpfig{AC}^2=\mpfig{BC}^2$.
```

CLI usage:

```sh
./build/micropost-cli line --size 24 --scale 1.26 \
  --setup examples/byrne/inline/triangle/setup.mp \
  --fig AB=examples/byrne/inline/triangle/AB.mp \
  --fig AC=examples/byrne/inline/triangle/AC.mp \
  --fig BC=examples/byrne/inline/triangle/BC.mp \
  --fig A=examples/byrne/inline/triangle/angleA.mp \
  examples/byrne/inline/triangle/line.tex out.svg
```

`examples/byrne/inline/` contains a triangle example and an authentic Book I
Proposition 5 example with composite referential triangle figures. See
`examples/byrne/README.md` for the file layout and mechanics. Notes:

- Inline line splicing is **SVG-only** for now; `micropost_render_line`
  returns an error for PostScript output.
- `\mpfig{name}` is a MicroPost preprocessor macro, not a native MicroTeX
  command; the line is still a single mixed-mode MicroTeX line.
- `scale` multiplies the natural snippet size in bp (0 or 1 = natural) and
  is independent of the text size: the examples now use 1.26/1.5 (3× the
  original 0.42/0.5), so the inline figures are larger while the text stays
  at `--size 24`. In C each figure has its own
  `micropost_inline_figure.scale`.
- Each snippet is rendered by re-running `setup_metapost` in its own embedded
  mplib instance, so snippets are independent and deterministic.

`make byrne` renders both the figures and the two inline lines into
`build/examples/byrne/`, and `make byrne-test` (also `ctest -R byrne`) checks
all 11 figures plus both inline lines (including that the number of embedded
figures matches the number of `\mpfig` references).

### automata.mp 0.3

Gabriele Puppis's `automata.mp` 0.3 (finite-state machines, labelled graphs
and trees; LPPL) is embedded unmodified as `resources/metapost/automata.mp`.
Its node and edge labels use `btex ... etex` and are typeset by MicroTeX.
`verbatimtex ... etex` preambles are now stripped before MetaPost execution
(MicroTeX's packages replace the LaTeX preamble), so the upstream
`example.mp` runs unmodified.

`examples/automata/` contains **10 working examples**:

- the upstream 7×10 grid example (mixed shapes, arrows, loops, enclosure)
- 2-state even-ones DFA with loops and curved transitions
- 3-state NFA with dashed/bold arrows and incoming arrow
- node-shape sheet and node border/filling style sheet
- arrow-style chain (solid, bold, dash, bolddash)
- binary tree (`tree.t(3,2)`) with parent/child arrows
- labelled graph with curved edges and an enclosed subset
- incoming/outgoing start/finish arrows
- a MicroTeX-captioned DFA for strings ending in `01`

```sh
make automata       # -> build/examples/automata/*.svg
make automata-test  # also ctest -R automata
```

Details are in `examples/automata/README.md`.

### Transparency marker

For library authors, a MetaPost fill or draw may carry:

```mp
fill p withcolor c withprescript "MICROPOST-ALPHA:" & decimal a
```

where `a` is in `[0,1]`. SVG output writes the alpha channel; PostScript has
no standard transparency and currently draws these fills opaque. This is an
opt-in MicroPost convention, not part of MetaPost; the `geom2d-tra.mp` branch
shows the pattern.

### Emacs dynamic module and `mp-` inline math previews

`emacs/micropost-module.c` exposes the C API to Emacs:

```elisp
(micropost-version)
(micropost-render INPUT KIND &optional FORMAT SIZE
                  MODE DISPLAY WIDTH BACKGROUND)
```

where `KIND` is `"tex"`, `"mp"` or `"figure"`, `FORMAT` is `"svg"` (default)
or `"ps"`, and the optional TeX layout arguments are `MODE` (`"math"`,
`"mixed"` or `"document"`), `DISPLAY`, `WIDTH` and `BACKGROUND`.
`emacs/micropost.el` loads the module and adds a self-contained `mp-`
inline preview library (similar in scope to `math-preview`, but rendered
entirely by MicroPost — no npm, Node.js, MathJax or TeX Live needed):

- `mp-tex-preview-all`, `mp-tex-preview-region`, `mp-tex-preview-at-point`
- `mp-tex-preview-clear-all`, `mp-tex-preview-clear-region`,
  `mp-tex-preview-clear-at-point`
- `mp-tex-preview-increment-scale`, `mp-tex-preview-decrement-scale`
- `mp-tex-preview-increment-scale-in-region`,
  `mp-tex-preview-decrement-scale-in-region`
- `mp-tex-preview-increment-scale-everywhere`,
  `mp-tex-preview-decrement-scale-everywhere`
- `mp-tex-preview-copy-svg` and `mp-preview-*` aliases for all of the above.
- `mp-svg-overlay-line-at-point` overlays an SVG file over the current line,
  resolving the file via `mp-svg-overlay-line-file-function` (or a
  `completing-read` file prompt with directory navigation), leaving
  `mp-svg-overlay-line-trim` characters uncovered at the left/right edges and
  scaling the image uniformly to `fill-column` width; short lines still work.
  `mp-svg-overlay-line-clear-all`, `...-clear-region`, and
  `...-clear-at-point` remove only these full-line overlays while leaving TeX
  previews untouched.

It scans buffers for `$...$`, `$$...$$`, `\(...\)`, `\[...\]` and common
math environments (`equation`, `align`, `gather`, `multline`, ...), renders
each snippet through the dynamic module, and puts an SVG `display` overlay
over the original TeX (with an image keymap for clearing, scaling and copying
the SVG). Previews follow the buffer foreground colour and can use a
transparent or matching background, so they work with light and dark themes.
Everything is customizable via `mp-tex-preview-*` variables; see
`emacs/README.md` for the full command/keymap/customization reference.

Build and try it:

```sh
make emacs
MICROPOST_MODULE=$PWD/build/micropost-module.so \
  emacs --batch -Q -l emacs/micropost.el \
  --eval '(message "%s" (substring (micropost-render "x^2+1" "tex") 0 60))'
```

`ctest -R emacs` runs the module checks and the ERT preview suite
(`tests/test_emacs_preview.el`).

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
tools/embed_resources.cpp build-time resource embedder
packaging/Makefile       package-local Makefile (builds the module on first use)
guix.scm                 Guix manifest for building/installing
emacs/                   dynamic module, package descriptor and mp- preview library
examples/                metapost_only.mp, venn.mp, formula.tex, diagram.tex
examples/mp-geom2d/      73 curated mp-geom2d examples
examples/mcf2graph/      44 curated mcf2graph examples (602 molecules in sheets)
examples/makecirc/       19 curated makecirc circuit examples
examples/mpchess/        22 curated mpchess chess-diagram examples
examples/gaussian/       Gaussian scatter/histograms + PCA circles and tiled heatmaps
examples/byrne/          byrne.mp figures + inline referential figure lines
examples/automata/       10 curated automata.mp finite-state-machine examples
tests/                   C API, CLI, Emacs, curated-library, Gaussian, byrne and automata tests
third_party/mplib/       generated MetaPost 3.00 C sources + minimal config
third_party/MicroTeX/    MicroTeX fork (static library)
resources/               embedded TeX files, fonts, plain.mp, micropost.mp prelude
resources/metapost/      adapted geom2d*.mp, mcf2graph.mp/main_lib.mcf, makecirc.mp,
                         latex.mp shim, mpchess*.mp, fiziko.mp, hatching.mp,
                         byrne.mp, automata.mp, micropost.mp prelude, base files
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
- The automatically loaded `micropost.mp` prelude: `textext(s)` / `TEX(s)`
  for prose+math strings, `thelabel` override so plain `label("...")` strings
  use MicroTeX, `lblPreambule`, and the `MICROPOST-ALPHA` marker.
- mp-geom2d 1.4: all 73 curated examples (72 upstream figure examples + the
  MicroPost showcase) render as SVG with geometry, transparency and MicroTeX
  labels.
- mcf2graph 5.34: all 44 curated example files render, including 14 category
  sheets covering 602 molecules and individual molecules/annotated figures.
- makecirc 1.1: all 19 curated circuit examples render (SVG and PS) with
  MicroTeX-typeset component labels and annotations; the `latex.mp` shim
  replaces the old external-LaTeX/two-pass workflow.
- mpchess 0.9: all 22 curated examples render: boards, FEN/PGN positions,
  every board theme (including hatched Wood/Classical via `hatching.mp`),
  mpchess/cburnett/skak pieces, coordinates, players, arrows/marks/comments
  and the MicroPost showcase. Coloured labels work via MetaPost `withcolor`
  carried to MicroTeX shapes.
- Gaussian data figures: a deterministic 100-point bivariate-normal scatterplot,
  its two marginal histograms, and a combined scatterplot with top/right
  marginal histograms; plus plain-MetaPost PCA (`sp_pca` via Jacobi
  eigen-decomposition) with unit correlation circles and blue-grey-vermillion
  tiled heatmaps for the 100-point 2-D data and a deterministic 10 x 8
  Gaussian dataset, all as vector SVG with MicroTeX labels.
- byrne.mp 0.2.5: 11 individual Byrne-style figures render as SVG, and
  `micropost_render_line` splices scaled MetaPost referential figures into a
  mixed prose/math MicroTeX line (triangle and Book I Proposition 5 inline
  examples).
- automata.mp 0.3: 10 finite-state-machine/graph/tree examples (including the
  upstream example) render as SVG with MicroTeX-typeset labels.
- Emacs dynamic module with `mp-` inline TeX previews (SVG overlays rendered
  in-process by MicroPost; no npm or TeX Live dependency) and an ERT test
  suite covering scanning, overlays, scaling, clearing, copying and options.

Known limits, deliberately left for the next step:

- Plain string labels now work through MicroTeX, but explicit `infont`,
  `glyph`/TFM operations and TeX `defaultfont` metric fidelity are still not
  provided; string labels are typeset in MicroTeX's mixed mode at the label
  size.
- `verbatimtex ... etex` blocks are ignored, since MicroTeX has no preamble.
- Transparency from `MICROPOST-ALPHA` is carried into SVG (`fill-opacity`);
  standard PostScript has no alpha, so PS output draws those fills opaque.
- MetaPost specials (`withprescript` other than the built-in label/alpha
  markers, `special`) are not passed through to the output; the 3D/HTML/PS
  specific special extensions are out of scope. Luamplib's
  `withtransparency` is not a MetaPost primitive here; the adapted
  `geom2d-tra.mp` uses the marker instead.
- PDF and PNG are not emitted directly; SVG and PostScript are. (The bundled
  mplib still has its own PS/SVG backends compiled because `mp.c` references
  them at link time, but MicroPost uses its own exporters.)
- MetaPost text nodes (`mp_text_code`) are not exported directly; plain
  string labels bypass TFM text nodes through the `thelabel` override, and
  `btex`/`textext` labels are emitted as MicroTeX outlines. MicroTeX
  images/marks (`\includegraphics`, `\mark`) are not rendered.
- mcf2graph's `write`-based MOL/text-report outputs and `outputtemplate`
  per-molecule file splitting are not implemented; `allm` results are combined
  into one SVG/PS buffer.
- The `latex.mp` shim ignores `initlatex(...)` preambles. Packages MicroTeX
  already supports work normally; a custom macro placed in an `initlatex`
  preamble is not executed (makecirc's `\kohm`/`\modarg` are built into the
  prelude).
- mpchess's `set_coordinates_font()` has no effect (coordinates are always
  MicroTeX text, scaled to the board); FEN/PGN files are still read from disk
  when the `*_file` APIs are used (inline FEN/PGN strings need no files).
- Inline figure lines (`micropost_render_line`) currently support SVG only;
  the embedded inline figures are not available in PostScript lines yet. Each
  snippet is rendered in a fresh mplib instance with `setup_metapost`, so
  setup size affects line-rendering time.
- byrne.mp's `TEX` fallback (outside MicroPost) still uses the classic
  external-LaTeX path; under MicroPost the `textext` path is used.
- The MicroTeX engine is process-global; calls are serialized by a mutex.

The Emacs package now builds on the module with inline `mp-` math previews;
possible next steps are async/large-buffer rendering, Org-mode integration,
and embedding fonts directly into the library rather than extracting them to
a cache directory.

## Licences

MicroPost itself is GPL-3.0-or-later (see `LICENSE`). The vendored engines
and bundled resources keep their own licences; see `THIRD_PARTY_NOTICES` for
the full attribution list, including MicroTeX (MIT), MetaPost/mplib
(public-domain sources and LGPL-3.0-or-later), the MetaPost packages (LPPL,
GPL, MIT, and public domain), and the bundled fonts (GUST Font License and
SIL OFL).
