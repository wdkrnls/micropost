#!/usr/bin/env bash
# Render and check the Gaussian dataset figures:
#   scatter, histograms, joint,
#   pca-2d-circle, pca-2d-heatmap,
#   pca-8d-circle, pca-8d-individuals-heatmap, pca-8d-variables-heatmap.
# usage: run_gaussian_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]
set -u
CLI_ARG="${1:?usage: run_gaussian_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]}"
DIR_ARG="${2:?}"
OUT_ARG="${3:-}"
CLI="$(cd "$(dirname "$CLI_ARG")" && pwd)/$(basename "$CLI_ARG")"
DIR="$(cd "$DIR_ARG" && pwd)"
if [ -n "$OUT_ARG" ]; then
  mkdir -p "$OUT_ARG"
  OUT="$(cd "$OUT_ARG" && pwd)"
  CLEAN=0
else
  OUT="$(mktemp -d "${TMPDIR:-/tmp}/micropost-gaussian.XXXXXX")"
  CLEAN=1
  trap 'rm -rf "$OUT"' EXIT
fi

FIGURES="scatter histograms joint pca-2d-circle pca-2d-heatmap pca-8d-circle pca-8d-individuals-heatmap pca-8d-variables-heatmap"

fail=0
for f in $FIGURES; do
  if ! (cd "$DIR" && "$CLI" figure "$f.mp" "$OUT/$f.svg" >/dev/null 2>"$OUT/$f.err"); then
    echo "FAIL: $f.mp did not render" >&2
    grep -m1 -E '^! |^micropost-cli:' "$OUT/$f.err" >&2 || true
    fail=1
  else
    rm -f "$OUT/$f.err"
  fi
done

python3 - "$OUT" <<'PY' || fail=1
import os, re, sys, collections, xml.etree.ElementTree as ET
out = sys.argv[1]
point_colour = '#1f59c7'   # gPointC in gaussian.mp
bar_colour = '#b8d1f5'     # gBarFill in gaussian.mp
palette = ['#1a59c7', '#e5730d', '#269959', '#9940b2',
           '#cc2640', '#1494b8', '#8c5926', '#d954a1']
low_colour = '#0072b2'     # spLowC in statplots.mp (Okabe-Ito blue)
high_colour = '#d55e00'    # spHighC in statplots.mp (Okabe-Ito vermillion)
label_dark = '#1f1f1f'     # spLabelColor dark text

figures = ['scatter', 'histograms', 'joint', 'pca-2d-circle',
           'pca-2d-heatmap', 'pca-8d-circle',
           'pca-8d-individuals-heatmap', 'pca-8d-variables-heatmap']
for name in figures:
    path = os.path.join(out, name + '.svg')
    if not os.path.isfile(path):
        raise SystemExit(f'FAIL: missing {name}.svg')
    root = ET.parse(path).getroot()
    assert root.tag.endswith('svg'), name
    assert len(list(root.iter())) > 10, name

for name in ('scatter', 'histograms', 'joint'):
    path = os.path.join(out, name + '.svg')
    text = open(path, encoding='utf-8').read()
    points = text.count(f'fill="{point_colour}"')
    bars = text.count(f'fill="{bar_colour}"')
    if name in ('scatter', 'joint'):
        assert points == 100, f'{name}: expected 100 points, got {points}'
    else:
        assert points == 0, 'histograms: unexpected points'
    if name in ('histograms', 'joint'):
        # Tail bins can legitimately be empty; expect most of the 24 bars.
        assert bars >= 15, f'{name}: expected histogram bars, got {bars}'

# Correlation circles: every variable arrow/label uses a palette colour.
for name, n_vars in (('pca-2d-circle', 2), ('pca-8d-circle', 8)):
    text = open(os.path.join(out, name + '.svg'), encoding='utf-8').read()
    fills = collections.Counter(re.findall(r'fill="(#[0-9a-fA-F]+)"', text))
    for colour in palette[:n_vars]:
        assert fills[colour] >= 2, f'{name}: missing coloured arrow/label {colour}'
    extra = [c for c in palette[n_vars:] if fills[c]]
    assert not extra, f'{name}: unexpected palette colours {extra}'

# Heatmaps: rows*cols numeric cells + 41 colorbar swatches, white numbers,
# and solid blue/orange endpoints on the colour scale.
for name, cells in (('pca-2d-heatmap', 4),
                    ('pca-8d-individuals-heatmap', 80),
                    ('pca-8d-variables-heatmap', 64)):
    path = os.path.join(out, name + '.svg')
    text = open(path, encoding='utf-8').read()
    fills = collections.Counter(re.findall(r'fill="(#[0-9a-fA-F]+)"', text))
    baseline = {'#000000', '#ffffff', '#333333'}
    tiled = sum(n for c, n in fills.items() if c.lower() not in baseline)
    assert tiled >= cells + 20, f'{name}: too few heatmap tiles ({tiled})'
    assert len(fills) > 20, f'{name}: colour scale not visible'
    numeric_labels = fills['#ffffff'] + fills[label_dark]
    assert numeric_labels >= cells * 2, f'{name}: missing numeric cell labels'
    assert fills[low_colour] >= 1, f'{name}: missing low-end blue'
    assert fills[high_colour] >= 1, f'{name}: missing high-end orange'

print('Gaussian SVG checks passed')
PY

# Determinism: fixed seeds/data should give identical output twice.
for base in scatter pca-8d-variables-heatmap; do
  TMP2="$OUT/.$base.2.svg"
  if (cd "$DIR" && "$CLI" figure "$base.mp" "$TMP2" >/dev/null 2>&1); then
    cmp -s "$OUT/$base.svg" "$TMP2" || {
      echo "FAIL: $base figure is not deterministic" >&2
      fail=1
    }
  else
    echo "FAIL: second $base render failed" >&2
    fail=1
  fi
  rm -f "$TMP2"
done

if command -v rsvg-convert >/dev/null 2>&1 && command -v magick >/dev/null 2>&1; then
  for f in $FIGURES; do
    [ -s "$OUT/$f.svg" ] || continue
    png="$OUT/.check_$f.png"
    rsvg-convert --background-color white "$OUT/$f.svg" -o "$png" || { fail=1; continue; }
    sd="$(magick "$png" -colorspace gray -format '%[fx:standard_deviation]' info:)"
    if ! python3 -c "import sys; sys.exit(0 if float(sys.argv[1]) > 0.02 else 1)" "$sd"; then
      echo "FAIL: $f.png looks blank (stddev=$sd)" >&2
      fail=1
    fi
    rm -f "$png"
  done
fi

if [ "$fail" -eq 0 ]; then
  echo "8 Gaussian figures passed (scatter, marginal histograms, joint, 2-D/8-D PCA circles and heatmaps)"
else
  echo "Gaussian figure tests FAILED" >&2
fi
exit "$fail"
