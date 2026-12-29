# Gaussian data figures: histograms, PCA circles and tiled heatmaps

A deterministic MetaPost data-plotting and PCA example using only plain
MetaPost drawing primitives (no external data files, no R, no external
packages).

## Files

- `gaussian.mp` — generates 100 points from a bivariate normal distribution
  (mean `(0,0)`, both standard deviations `1`, correlation `0.5`, fixed
  `randomseed := 1234` via Box–Muller), bins them into 12 bins on the shared
  symmetric axis range, and defines `draw_gaussian_scatter`,
  `draw_gaussian_marginals` and `draw_gaussian_joint`.
- `scatter.mp` — bare scatterplot (100 blue points, axes, ticks, grid, title).
- `histograms.mp` — the two marginal histograms (x and y) side by side.
- `joint.mp` — scatterplot with the x marginal on top and the y marginal on
  the right, aligned to the same axes/bins.
- `statplots.mp` — reusable plain-MetaPost statistical toolkit:
  - `sp_pca(n, p)(X, Z, MEAN, SD, R, V, EIG, LOAD, SCORE)` — standardizes
    the columns of an `n x p` data matrix to zero mean / unit sample variance,
    builds the correlation matrix, diagonalizes it with Jacobi rotations,
    sorts eigenvalues descending, and returns the standardized data `Z`,
    the variable–PC correlations `LOAD = sqrt(EIG) * V` (loadings/circle
    coordinates) and the PC scores `SCORE = Z * V`.
  - `sp_heatmap(rows, cols, cellw, cellh, vmin, vmax, decimals, title)(M, rowLabels, colLabels)`
    — rectangular tiled heatmap with every numeric table value printed in its
    cell, row/column labels, title, and a 41-swatch color scale bar. The
    diverging color scale runs **Okabe–Ito blue** (`vmin`) → **light neutral grey**
    (`(vmin+vmax)/2`) → **Okabe–Ito vermillion/orange** (`vmax`). Heatmaps here are centered
    at zero (`-max|value|` to `+max|value|`), so average/zero is neutral grey
    and extreme values are saturated blue or orange.
  - `sp_correlation_circle(radius, p, pct1, pct2)(LOAD, NAMES)` — unit circle
    with `PC1`/`PC2` axes and variance percentages, inner 0.5 ring, and
    coloured arrows from the origin to `(corr(V,PC1), corr(V,PC2))`; arrow
    length is at most 1 (inside the circle) and labels sit at the arrow tips.
  - helpers `spColor`, `spFmt` (fixed-decimal string formatting), `spMaxAbs`.
- `pca2d.mp` — computes the 2-D PCA of the 100-point dataset from
  `gaussian.mp` on the correlation matrix (so `x` and `y` are standardized).
- `pca-2d-circle.mp` — PCA correlation circle for the 100-point 2-D dataset
  (arrows for `x` and `y`, eigenvalue percentages in the axis labels).
- `pca-2d-heatmap.mp` — original variables (`x`, `y`) vs synthetic principal
  components (`PC1`, `PC2`) heatmap of variable–PC correlations, with numeric
  values and colorbar.
- `gaussian8.mp` — deterministic **10 observations × 8 variables** Gaussian
  dataset (`randomseed := 2718`, Box–Muller). Eight standardized variables
  are generated in two correlated blocks: `V1..V4` have pairwise correlation
  `0.7`, `V5..V8` have pairwise correlation `0.45`, cross-block correlation
  zero. The file also computes the PCA (correlation-matrix) and scores.
- `pca-8d-circle.mp` — correlation circle for the 8-D dataset (all 8 variable
  arrows, first two PCs with explained-variance percentages).
- `pca-8d-individuals-heatmap.mp` — standardized data heatmap: 10
  individuals (`I1..I10`, rows) × 8 variables (`V1..V8`, columns), values
  are z-scores, symmetric color range rounded to half-integers. This is the
  "one row per individual" heatmap that is practical for 10 observations.
- `pca-8d-variables-heatmap.mp` — original variables (`V1..V8`, rows) vs
  all eight synthetic principal components (`PC1..PC8`, columns) heatmap of
  variable–PC correlations, with numeric values and colorbar.

## Running

Run the drivers from this directory (`input` resolves the local `.mp`
files), or use the Makefile:

```sh
# from the repository root
make gaussian        # -> build/examples/gaussian/*.svg (8 figures)
make gaussian-test   # render + validate all eight (also ctest -R gaussian)

# or directly
cd examples/gaussian
../../build/micropost-cli figure scatter.mp ../../build/examples/gaussian/scatter.svg
../../build/micropost-cli figure pca-2d-circle.mp ../../build/examples/gaussian/pca-2d-circle.svg
../../build/micropost-cli figure pca-8d-variables-heatmap.mp ../../build/examples/gaussian/pca-8d-variables-heatmap.svg
```

## Tests

`tests/run_gaussian_tests.sh` checks that:

- all eight SVGs parse and are non-blank;
- `scatter.svg` and `joint.svg` contain exactly 100 plotted point paths and
  none appear in `histograms.svg`;
- histogram bars are present in `histograms.svg` and `joint.svg`;
- the 2-D/8-D correlation circles contain the expected palette-coloured arrows
  and labels (2 and 8 variables respectively);
- the heatmaps contain the expected number of coloured tiles plus colorbar
  swatches, numeric cell labels with adaptive contrast, and blue/orange scale endpoints;
- repeated renders of the scatter and 8-D variables heatmap are byte-identical
  (deterministic datasets and rendering).

All labels and titles are typeset by MicroTeX (`textext`/`label`); points,
bars, axes, arrows, cells and colorbars are ordinary MetaPost paths/fills.
