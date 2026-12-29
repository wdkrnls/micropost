# makecirc in MicroPost

`makecirc.mp` is makecirc version 1.1 (2003) by GS Bustamante Argañaraz,
distributed under the LaTeX Project Public License 1.2 or later (see
`LICENSE.makecirc`, the upstream README). It is copied unmodified from
`~/Projects/makecirc/makecirc.mp`.

makecirc is a MetaPost library for electrical circuit diagrams: sources,
resistors, inductors, capacitors, diodes, transistors, transformers, meters,
switches, rheostats, junctions, wires, labels and annotations.

## Changes / compatibility layer

1. **`latex.mp` is a MicroPost compatibility shim.** Upstream `makecirc.mp`
   starts with `input latex;` and uses JL Diaz's `latex.mp`, which writes
   `btex...etex` labels to `<jobname>.mpt`, runs external LaTeX and requires a
   second MetaPost pass. MicroPost provides its own `resources/metapost/latex.mp`
   with the same API:

   - variables `LaTeXsetup`, `NumPic`, `LaTeXPic[]`;
   - `initlatex(string)` (accepted and ignored: MicroTeX needs no preamble);
   - `latex(string)` → `textext(string)` (returns a picture typeset by
     MicroTeX in mixed prose+math mode, so `"$V_1$"`, `"220 V"`,
     `"\textsf{M}"` all work in one call);
   - `latex(picture)` keeps the old alignment behaviour through `thelabel`.

   No `.mpt` file, no second run and no external LaTeX are needed.

2. **`\ohm`, `\kohm`, `\modarg`.** makecirc appends LaTeX definitions for
   these to `LaTeXsetup`:

   ```tex
   \def\ohm{\ensuremath{\,\Omega}}
   \def\kohm{\,k\ensuremath{\Omega}}
   \def\modarg#1#2{\setbox0=\hbox{$\mkern-1mu/#2^\circ$}...}
   ```

   `LaTeXsetup` is ignored by the shim, so equivalent MicroTeX definitions
   are included at the end of `resources/tex/prelude.tex`: `\ohm` already
   exists in MicroTeX; `\kohm` and `\modarg` are added there
   (`\kohm` → `\,k\Omega`, `\modarg{A}{B}` → `A/B^\circ`).

3. **`makecirc.mp` itself is unchanged.** Its symbols and drawing macros use
   only standard MetaPost paths, transforms and the `latex()` label API.

## Notes

- `initlatex(...)` arguments are ignored; packages that MicroTeX already
  knows (`amsmath`, `amssymb`, ...) work without being requested. A custom
  macro in a user `initlatex` preamble would have to be added to MicroTeX's
  prelude/resources instead.
- A source with several `beginfig ... endfig` circuits renders as one combined
  SVG (vertical contact sheet) or one PostScript page per circuit; the curated
  examples split the upstream `ejemplos.mp` into one file per circuit so each
  produces its own single-figure SVG.
