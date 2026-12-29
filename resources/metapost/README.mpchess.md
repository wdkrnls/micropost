# mpchess in MicroPost

`mpchess*.mp` are from **mpchess 0.9** (2024/12/16) by Maxime Chupin,
distributed under the LaTeX Project Public License 1.3c (see
`LICENSE.mpchess`); `mpchess-cburnett.mp` is GPLv2+ as stated there. They are
copied from `~/Projects/mpchess`.

Two upstream dependencies are also embedded (both fetched from CTAN):

- `fiziko.mp` — fiziko 0.3.0 by Sergey Slyusarev, GPLv3 or later
  (`LICENSE.fiziko`)
- `hatching.mp` — hatching 0.11 by B. Jackowski (public domain,
  `LICENSE.hatching`)

mpchess draws chessboards, pieces, coordinates, arrows, markers, comments and
FEN/PGN positions. The piece sets (`mpchess`, `cburnett`, `skak`) are pure
MetaPost paths; no font file is needed.

## Changes from upstream

1. **No `latexmp` under MicroPost.** `mpchess.mp` upstream ends its inputs
   with `if not known mplib: input latexmp fi;`. It now only loads `latexmp`
   when MicroPost's prelude (`mpcompat_version`) is absent. `textext()` and
   `TEX()` come from `micropost.mp`; player names and comments are typeset by
   MicroTeX in mixed prose+math mode.

2. **Coordinates use MicroTeX instead of TFM `infont`.** The board coordinate
   letters/ranks were drawn with

   ```mp
   draw _int_to_letter_w(j) infont _coords_font;
   ```

   which needs a TFM font that MicroPost does not provide. The eight
   occurrences are changed to `draw textext(...)`; the existing scaling and
   square-colour `withcolor` code is unchanged. `set_coordinates_font()` is
   still accepted for compatibility but has no effect (MicroTeX typesets the
   characters).

3. **Coloured labels work.** MicroPost's exporter now honours MetaPost's
   `draw <picture> withcolor c` on label placeholders: if a label placeholder
   has a non-black colour, the MicroTeX shapes are recoloured accordingly.
   This is what makes the coordinates take the square contrast colour and the
   player names appear white on the black header bars (it also fixes coloured
   labels such as mcf2graph's red atom annotations).

4. **`set_board_style` alias.** Upstream `tests/test.mp` calls
   `set_board_style("pyramidal")`, while the library defines
   `set_board_type`. A small statement wrapper for the old name is added.

No other changes to `mpchess*.mp` were needed. FEN and PGN parsing, themes
(`BlueLichess`, `GreenLichess`, `BrownLichess`, `PinkPyramidalLichess`,
`Wood`, `Classical`, `Dotted`, `Colored`), piece sets, white/black views,
arrows, circles, crosses, possible moves, comments/main lines and the skak
piece module all work.

## Notes

- `mpchess-cburnett.mp` only defines the cburnett piece pictures; the
  `transparence()` helper for arrows/coloured squares is the classic
  picture-blending implementation (no luamplib `withtransparency` needed).
- FEN/PGN files are read with `readfrom`; in the curated examples the FEN/PGN
  data is embedded as strings, so no external files are required. A file name
  passed to `build_chessboard_from_fen_file(...)` is looked up in the current
  directory and the embedded MetaPost resource directory.
- A source with several `beginfig ... endfig` positions produces one combined
  SVG (vertical contact sheet) or one PostScript page per position.
