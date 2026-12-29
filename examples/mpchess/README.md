# mpchess examples

Examples for the adapted **mpchess 0.9** chess-diagram library. They use the
embedded `mpchess*.mp`, `fiziko.mp` and `hatching.mp`; pieces are vector paths
and labels/coordinates are typeset by MicroTeX. No external files or TeX
installation are needed.

```sh
make mpchess       # render all 22 to build/examples/mpchess/**/*.svg
make mpchess-test  # render + validate all of them (also in ctest)
./build/micropost-cli figure examples/mpchess/02-start-position.mp board.svg
```

## Contents (22 files)

### Boards and positions

| File | Shows |
|------|-------|
| `01-empty-board.mp` | empty BlueLichess board, coordinates outside |
| `02-start-position.mp` | initial position with White/Black player bars |
| `03-fen-sicilian.mp` | Sicilian position from a FEN string |
| `04-fen-italian.mp` | Italian Game position from a FEN string |
| `05-fen-endgame.mp` | king-and-pawn endgame from FEN |
| `06-fen-tactics.mp` | tactical puzzle position from FEN |
| `07-pgn-last-move.mp` | PGN game, last-move highlight at half-move 6 |
| `08-pgn-black-view.mp` | same PGN position from Black's side |

### Board themes

| File | Theme |
|------|-------|
| `09-theme-green-lichess.mp` | GreenLichess |
| `10-theme-brown-lichess.mp` | BrownLichess |
| `11-theme-pink-pyramidal.mp` | PinkPyramidalLichess (bevelled squares) |
| `12-theme-wood.mp` | Wood (works with the embedded `hatching.mp`) |
| `13-theme-classical.mp` | Classical (hatched dark squares) |
| `14-theme-dotted.mp` | Dotted |

### Piece sets and views

| File | Shows |
|------|-------|
| `15-pieces-cburnett.mp` | cburnett piece set |
| `16-pieces-skak.mp` | skak piece set |
| `17-players-side.mp` | coordinates outside, player names on the side |
| `21-skak-pieces-sheet.mp` | all 12 skak pieces on a coloured sheet |

### Annotations and analysis

| File | Shows |
|------|-------|
| `18-arrows-and-marks.mp` | coloured squares, clear areas/files/ranks, arrows, circles, crosses, pyramidal board |
| `19-possible-moves.mp` | legal-move markers for a pawn |
| `20-comments-and-lines.mp` | positional comment (`?!`) and white/black variation lines |

### MicroPost showcase

| File | Shows |
|------|-------|
| `22-micropost-showcase.mp` | Ruy Lopez FEN board with players on the side, a coloured arrow, a circled bishop and a MicroTeX `textext()` caption (`1.e4 e5 2.Nf3 Nc6 3.Bb5 a6`) |

Both SVG and PostScript work:

```sh
./build/micropost-cli figure --format ps examples/mpchess/22-micropost-showcase.mp out.ps
```
