# mcf2graph in MicroPost

`mcf2graph.mp`, `main_lib.mcf` and `template_lib.mcf` are from **mcf2graph
5.34** (2026-12-28) by Akira Yamaji, distributed under the MIT licence (see
`LICENSE.mcf2graph`; the upstream `CHANGELOG` is included as
`CHANGELOG.mcf2graph`). They are copied from `~/Projects/mcf2graph`.

mcf2graph converts Molecular Coding Format (MCF) strings into molecular
structure diagrams. Its core drawing uses MetaPost paths for atoms and bonds,
so it runs under MicroPost almost unchanged; the annotations use MetaPost's
`label("...")` strings.

## Changes from upstream

1. **`loadm("filename")` syntax fix.** In `loadm()`, the upstream text

   ```mp
   file_input:=$&".mcf";
   ```

   is tokenised by MetaPost as `$&` (a suffix variable) followed by a string,
   which fails with *Equation cannot be performed (unknown string=numeric)*
   or loops in error recovery. It is changed to

   ```mp
   file_input := $ & ".mcf";
   ```

   so `loadm("template_lib")`-style calls work. No other line of
   `mcf2graph.mp` was changed.

2. **Plain `label("...")` strings use MicroTeX.** `mcf2graph` sets
   `defaultfont:="uhvr8r"` and writes annotations such as
   `label.lrt("EN:"&EN,(w,h))`. MicroPost has no TFM fonts. Its prelude
   (`micropost.mp`, loaded before user code) replaces plain's `thelabel` so
   string labels go through `textext(s) scaled defaultscale`, which MicroTeX
   typesets in mixed prose+math mode. Thus all template/ext annotations work
   without any TeX font files. `textext()`/`TEX()` may also be used directly
   for explicit MicroTeX labels.

3. **No TeX, no external files.** `main_lib.mcf` and `template_lib.mcf` are
   embedded next to `mcf2graph.mp` and are found by `loadm(...)` through the
   resource lookup. Nothing needs to be in the current directory (a
   `mcf2graph.mp` in the current directory still takes precedence, as in
   standard MetaPost).

4. **Output model.** Upstream `mpost` writes one file per molecule, using
   `outputtemplate` (`%3c-%{EN_}.svg`), and can also write MOL/report files
   with `write`. MicroPost captures MetaPost's shipped-out figures as edge
   lists and renders them into the single SVG/PostScript returned by the API:

   - `beginfigm ... endfigm` produces one figure;
   - `allm` produces one figure per selected molecule, rendered by MicroPost
     as a vertical contact sheet in SVG (or multiple pages in PostScript);
   - `outputtemplate`, MOL output and the text report (`sw_output` bits
     `MOL2k`, `MOL3k`, `Report`) are not produced; the default `Fig` output
     and the drawing itself work normally.

5. **Error handling.** mplib instances are created with `halt_on_error = 1`
   so syntax/runtime errors are reported immediately instead of entering
   non-interactive error-recovery loops.

The library has 602 entries in `main_lib.mcf` (3 are `LV:-` prototype rows
excluded by the default `loadm()` filter) and 3 entries in `template_lib.mcf`.
The curated examples render 599 main-library molecules plus the 3 template
molecules across 14 category sheets, plus individual molecules and manual
figures.
