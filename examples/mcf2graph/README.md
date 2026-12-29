# mcf2graph examples

Examples for the adapted **mcf2graph 5.34** molecular-structure library.
All of them use the embedded `mcf2graph.mp`, `main_lib.mcf` and
`template_lib.mcf`; no external files or TeX installation are needed.

```sh
make mcf2graph       # render all 44 files to build/examples/mcf2graph/
make mcf2graph-test  # render + validate all of them (also in ctest)
./build/micropost-cli figure examples/mcf2graph/molecules/benzene.mp benzene.svg
./build/micropost-cli figure examples/mcf2graph/galleries/amino-acids.mp amino.svg
```

## Contents (44 files)

### `molecules/` — 27 single-molecule examples

One figure per file, selected from `main_lib.mcf` by name:

- amino acids: glycine, L-alanine, L-valine, L-phenylalanine, L-tryptophan,
  L-proline, L-cysteine, L-arginine
- aromatic / synthetic: benzene, naphthalene, anthracene, coronene
- sugars: glucose-1, D-glucose
- biological / drugs: caffeine, cholesterol, paclitaxel
- antibiotics: amoxicillin, penicillin-G, ampicillin
- pesticides/PFAS/pigments/toxins: pp-DDT, PFOA, tartrazine, aflatoxin-B1,
  tetrodotoxine
- nucleic acids: adenine, guanine

### `galleries/` — 14 category sheets

Each sheet selects a category from `main_lib.mcf` and calls `allm`, producing
a vertical contact sheet with every molecule of that category:

| File | Molecules | Source category |
|------|-----------|-----------------|
| `nucleic-acids.mp` | 6 | nucleic acid |
| `amino-acids.mp` | 23 | amino acid |
| `biological.mp` | 112 | biological |
| `sugars.mp` | 19 | sugar |
| `aromatics.mp` | 8 | aromatic |
| `synthetic.mp` | 13 | synthetic |
| `pigments.mp` | 10 | pigment |
| `pfas.mp` | 40 | pfas |
| `mycotoxins.mp` | 13 | mycotoxin |
| `marine-toxins.mp` | 5 | marine toxine |
| `pesticides.mp` | 264 | pesticide |
| `antibacterials.mp` | 44 | antibacterial |
| `antibiotics.mp` | 42 | antibiotics |
| `templates.mp` | 3 | `template_lib.mcf` (annotated examples) |

Together the category sheets render **599 main-library entries plus 3 template
molecules = 602 molecules** in 14 files. (The three `LV:-` prototype rows in
`main_lib.mcf` are excluded by `loadm()`'s default filter; the Adenine
prototype is also available individually via `molecules/adenine.mp`.)

### `manual/` — 2 syntax examples from the mcf2graph manual

- `bond-numbering.mp` — atom/bond numbering with arrows and edge annotations
  (plain MetaPost `label` strings now typeset through MicroTeX).
- `chain-angles.mp` — chain angles with edge annotations.

### `showcase/` — 1 MicroPost-specific example

- `micropost-benzene.mp` — an mcf2graph benzene ring inside a frame with
  `textext()` prose+math labels (`Benzene $C_6H_6$`, etc.) typeset by
  MicroTeX.

## Notes

- The core molecules are drawn with mcf2graph's own vector paths, so they
  need no fonts. Template/manual annotations use plain MetaPost string labels,
  which MicroPost routes through MicroTeX's mixed prose+math mode.
- A gallery is a multi-figure MetaPost run: in SVG it is one tall image with
  all molecules stacked vertically; in PostScript each molecule is a page.
- `beginfigm ... endfigm` with `drawm("...")` works as in the manual; see
  `manual/` for two examples with `++` annotation blocks.
