# byrne.mp examples: figures and inline referential lines

Examples for Sergey Slyusarev's **byrne.mp 0.2.5** (from `byrne-latex`,
GPLv3+; see `resources/metapost/LICENSE.byrne`). The figures adapt
`byrne-euclid`'s `byrne-en-latex.tex` (CC-BY-SA 4.0, by Sergey Slyusarev).

```sh
make byrne       # figures + inline lines -> build/examples/byrne/
make byrne-test  # render + validate all of them (also ctest -R byrne)
```

## 1. Individual figures (`figures/`, 11 files)

Each file is a standalone MetaPost source using `input byrne;` and renders
directly to SVG:

```sh
./build/micropost-cli figure examples/byrne/figures/06-prop-I-1-equilateral.mp out.svg
```

- `01-right-triangle.mp` — introductory right triangle from `byrne-latex.tex`
- `02-definition-angle.mp` — coloured angle definition
- `03-definition-circle-sectors.mp` — circle divided into coloured sectors
- `04-definition-surface.mp` — coloured surface rectangle
- `05-definition-quadrilateral.mp` — quadrilateral with coloured diagonals
- `06-prop-I-1-equilateral.mp` — Book I, Proposition 1 construction
- `07-prop-I-2-copy-line.mp` — Book I, Proposition 2 construction
- `08-prop-I-5-isosceles.mp` — Book I, Proposition 5 isosceles triangle
- `09-prop-I-6-equal-angles.mp` — triangle with equal angles
- `10-circle-diameter.mp` — circle with coloured diameters/radii
- `11-two-circles-construction.mp` — two-circle construction with dotted lines

The wrapper follows `byrne.sty`: the figure body runs in
`startMainPictureMode`, with `scaleFactor := 1/3`,
`generateAngleSynonyms`, `generateCircleSynonyms`, `generateLineSynonyms`
and `stopMainPictureMode`. `byrne.mp` was minimally adapted so its point-label
renderer uses MicroTeX's `textext()` with `\pointlabel` (defined in the
MicroTeX prelude) instead of metafun/TEX external files.

## 2. Inline referential figures (`inline/`)

The two directories `inline/triangle/` and `inline/isosceles/` show the
spliced-line feature. Each contains:

- `setup.mp` — main-figure state: `input byrne;`, points, `byLineDefine`,
  `byAngleDefine`, synonyms, etc. (no `beginfig` needed)
- snippets such as `AB.mp` or `fig1.mp` — MetaPost code drawing a small
  referential figure from that state, e.g.
  `startAutoLabeling; draw byNamedCompoundLine(1cm, 0)(AB); stopAutoLabeling;`
- `figs.txt` — `NAME FILE` pairs mapping `\mpfig{NAME}` references to snippets
- `line.tex` — one mixed prose/math line using `\mpfig{NAME}`
- `scale.txt` — scale applied to the natural snippet size (in bp)

The examples use `1.26` (triangle) and `1.5` (isosceles), which is 3× the
original `0.42` / `0.5` sizes; the text stays at `--size 24`. Scale is
independent of the text size: increase a figure's scale further to make only
the figures larger (the line box grows automatically to fit). Per-figure
scales can also be set independently through `micropost_inline_figure.scale`
in C.

Render one with:

```sh
./build/micropost-cli line --size 24 --scale 1.26 \
  --setup examples/byrne/inline/triangle/setup.mp \
  --fig AB=examples/byrne/inline/triangle/AB.mp \
  --fig AC=examples/byrne/inline/triangle/AC.mp \
  --fig BC=examples/byrne/inline/triangle/BC.mp \
  --fig A=examples/byrne/inline/triangle/angleA.mp \
  examples/byrne/inline/triangle/line.tex out.svg
```

`triangle/line.tex` is:

```tex
In $\mpfig{AB} + \mpfig{AC}$ the angle $\mpfig{A}$ is a right angle; therefore $\mpfig{AB}^2+\mpfig{AC}^2=\mpfig{BC}^2$.
```

`isosceles/line.tex` uses authentic Book I Proposition 5 referential
figures (line segments, a common angle, and two composite small triangle
figures):

```tex
In $\mpfig{AB}=\mpfig{AC}$, the angle $\mpfig{BAC}$ is common, and $\mpfig{AD}=\mpfig{AE}$;
in the two small figures $\mpfig{fig1}$ and $\mpfig{fig2}$ we get
$\mpfig{BE}=\mpfig{CD}$ and $\mpfig{BD}=\mpfig{CE}$.
```

How it works:

1. Each MetaPost snippet is rendered in the `setup.mp` state (with
   `startOffspringPictureMode`/`stopOffspringPictureMode` when `byrne.mp` is
   loaded) to an SVG fragment and natural size in bp.
2. In the TeX line every `\mpfig{NAME}` is replaced by
   `\vcenter{\gmgraphics{ID}{width}{height}}`, so MicroTeX lays out a box of
   the right size, vertically centred on the math axis.
3. After MicroTeX lays out the line, each image record is replaced by the
   corresponding SVG fragment (scaled into the box; clip-path IDs are made
   unique per occurrence). The output is one SVG line with real vector
   figures embedded.

The same operation is available in C as `micropost_render_line()`; see
`include/micropost.h` and the README. Inline line output is SVG-only for now.
