# mp-geom2d in MicroPost

These files are `mp-geom2d` version 1.4 (2025/12/03) by Jean-Michel Sarlat and
Maxime Chupin, distributed under the LaTeX Project Public License 1.3c (see
`LICENSE.geom2d`). They are copied from the upstream `geom2d*.mp` files in
`~/Projects/mp-geom2d` and adapted to run under MicroPost.

Upstream files copied:

```
geom2d.mp  geom2d-arc.mp  geom2d-c2d.mp  geom2d-fct.mp  geom2d-lbl.mp
geom2d-plt.mp  geom2d-rep.mp  geom2d-tra.mp  geom2d-svgnames.mp
geom2d-main.mp
```

## Changes from upstream

1. **No `latexmp` under MicroPost.** `geom2d.mp` upstream starts with
   `if not known mplib: input latexmp fi;`. It now only loads `latexmp` when
   MicroPost's prelude (`mpcompat_version`) is not present. Under MicroPost,
   `textext()` and `TEX()` come from `micropost.mp` and call `maketext()`:
   MicroTeX typesets the string in mixed prose+math mode, so plain text is
   upright with spaces and `$...$` / `\(...\)` are mathematics.

2. **Real transparency in SVG output.** `geom2d-tra.mp` provides
   `colorieAvecTransparence` / `gddAlphaFill`. Under MicroPost it emits
   `withprescript "MICROPOST-ALPHA:<a>"`, which MicroPost's exporter turns into
   an alpha channel (`fill-opacity`) in SVG. The upstream luamplib
   `withtransparency` path and classical MetaPost pseudo-transparency path are
   kept for other engines. (PostScript has no standard transparency; the PS
   exporter currently draws these fills opaque.)

3. **Re-input guards.** Each subfile starts with a guard such as

   ```mp
   if known mpgdd_lbl_loaded: endinput fi;
   numeric mpgdd_lbl_loaded; mpgdd_lbl_loaded := 1;
   ```

   because some upstream examples explicitly `input geom2d-lbl;` (and friends)
   after `input geom2d;`, which otherwise redefines macros and stops with
   MetaPost errors.

4. **`ColorieAvecTransparence` spelling.** One example uses the capitalised
   variant; `geom2d-tra.mp` adds a statement wrapper for it.

5. **Support files.** `graph.mp`, `marith.mp`, `sarith.mp`, `boxes.mp`,
   `format.mp`, `string.mp`, `texnum.mp`, `troffnum.mp` and `TEX.mp` are the
   standard MetaPost base files needed by `input graph;` inside `geom2d.mp`.
   `svgnames.mp` is a tiny alias because some examples write
   `input svgnames;` while geom2d's colour table is `geom2d-svgnames.mp`.
   `K001-1.dat` and `K001-2.dat` are the data files for the `K001` examples
   (upstream keeps them in `doc/`).

The external prelude `micropost.mp` also defines `lblPreambule`, a latexmp
variable that one example assigns to; it is accepted and ignored because
MicroTeX needs no LaTeX preamble.
