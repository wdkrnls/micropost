#!/usr/bin/env bash
# Smoke tests for micropost-cli: all three modes, both formats, plus checks
# that the outputs are complete, parseable and actually contain ink.
set -u

CLI="${1:?usage: run_tests.sh path/to/micropost-cli}"
ROOT="$(cd "$(dirname "$0")/.." && pwd)"
EX="$ROOT/examples"
OUT="$(mktemp -d "${TMPDIR:-/tmp}/micropost-tests.XXXXXX")"
trap 'rm -rf "$OUT"' EXIT

fail=0
check() {
  if ! "$@"; then
    echo "FAIL: $*" >&2
    fail=1
  fi
}

has_cmd() { command -v "$1" >/dev/null 2>&1; }

# 1. Pure MetaPost (no TeX in source)
"$CLI" mp "$EX/metapost_only.mp" "$OUT/mp.svg" || fail=1
"$CLI" mp --format ps "$EX/metapost_only.mp" "$OUT/mp.ps" || fail=1

# 2. Standalone MicroTeX formula and diagram
"$CLI" tex "$EX/formula.tex" "$OUT/formula.svg" || fail=1
"$CLI" tex --format ps "$EX/formula.tex" "$OUT/formula.ps" || fail=1
"$CLI" tex "$EX/diagram.tex" "$OUT/diagram.svg" || fail=1
"$CLI" tex --format ps "$EX/diagram.tex" "$OUT/diagram.ps" || fail=1
"$CLI" tex '\begin{pmatrix}a&b\\c&d\end{pmatrix}' "$OUT/matrix.svg" || fail=1
"$CLI" tex --background '#ffffff' '\sum_{n=1}^\infty \frac{1}{n^2} = \frac{\pi^2}{6}' "$OUT/sum.svg" || fail=1
"$CLI" tex --mode mixed 'The value is $\alpha^2+\beta^2$.' "$OUT/mixed.svg" || fail=1
"$CLI" tex --mode document '\section{Test} Inline $a^2+b^2=c^2$.' "$OUT/doc.svg" || fail=1

# 2b. The resources embedded in the library (no MICROPOST_RES, fresh cache)
env -u MICROPOST_RES XDG_CACHE_HOME="$OUT/cache" "$CLI" sample --output "$OUT/embedded.svg" || fail=1
check test -s "$OUT/embedded.svg"
env -u MICROPOST_RES XDG_CACHE_HOME="$OUT/cache" "$CLI" figure "$EX/venn.mp" "$OUT/embedded_venn.svg" || fail=1
check test -s "$OUT/embedded_venn.svg"

# 3. MicroPost: MetaPost geometry + MicroTeX btex labels
"$CLI" figure "$EX/venn.mp" "$OUT/venn.svg" || fail=1
"$CLI" figure --format ps "$EX/venn.mp" "$OUT/venn.ps" || fail=1
"$CLI" figure "$EX/venn.mp" "$OUT/venn2.svg" || fail=1
cmp -s "$OUT/venn.svg" "$OUT/venn2.svg" || { echo "FAIL: output not deterministic" >&2; fail=1; }
cmp -s "$OUT/venn.svg" "$OUT/embedded_venn.svg" || { echo "FAIL: embedded resources differ" >&2; fail=1; }

# Rotated and scaled labels, and several figures in one run.
cat > "$OUT/rot.mp" <<'EOF'
beginfig(1);
  draw (0,0)--(4cm,0) withpen pencircle scaled 1bp;
  label(btex $\alpha+\beta$ etex rotated 30, (1cm, 1.2cm));
  label(btex $E=mc^2$ etex scaled 1.6, (2.5cm, 1.0cm));
  label.bot(btex \text{great} $x_1$ etex, (2cm, 0));
endfig;
end;
EOF
"$CLI" figure "$OUT/rot.mp" "$OUT/rot.svg" || fail=1
"$CLI" figure --format ps "$OUT/rot.mp" "$OUT/rot.ps" || fail=1
check grep -q 'matrix(0.866' "$OUT/rot.svg"
check grep -q 'concat' "$OUT/rot.ps"
cat > "$OUT/multi.mp" <<'EOF'
beginfig(1); draw fullcircle scaled 1cm; endfig;
beginfig(2); draw (0,0)--(1cm,0); endfig;
end;
EOF
"$CLI" mp "$OUT/multi.mp" "$OUT/multi.svg" || fail=1
"$CLI" mp --format ps "$OUT/multi.mp" "$OUT/multi.ps" || fail=1
check grep -q '%%Pages: 2' "$OUT/multi.ps"

# The micropost prelude: textext/TEX use MicroTeX mixed prose+math mode,
# and a MICROPOST-ALPHA prescript gives vector transparency in SVG.
cat > "$OUT/mixedtext.mp" <<'EOF'
beginfig(1);
  draw (0,0)--(3cm,0);
  label.top(textext("Plain words $x^2$"), (1.5cm,0));
  label.bot("Plain MetaPost string label", (1.5cm,0));
  fill fullcircle scaled 1cm withcolor red
    withprescript "MICROPOST-ALPHA:0.5";
  label.top(TEX("\(\alpha+\beta\)"), (2.5cm,1.5cm));
endfig;
end;
EOF
"$CLI" figure "$OUT/mixedtext.mp" "$OUT/mixedtext.svg" || fail=1
check grep -q 'fill="#ff0000" fill-opacity="0.502"' "$OUT/mixedtext.svg"
check grep -q 'fill="#000000"' "$OUT/mixedtext.svg"

# The adapted mp-geom2d library is available from the embedded resources.
cat > "$OUT/geom2d_smoke.mp" <<'EOF'
input geom2d;
gddU := 0.5cm;
beginfig(1);
  A = Point(0,0); B = Point(4,0); C = Point(1,3);
  T = Triangle(A,B,C);
  gddFill T withcolor AliceBlue;
  gddDraw T withcolor MidnightBlue;
  gddLabel.top(textext("$C$"), C);
  gddLabel.bot(textext("Base $AB$"), Milieu(A,B));
endfig;
end;
EOF
"$CLI" figure "$OUT/geom2d_smoke.mp" "$OUT/geom2d_smoke.svg" || fail=1
check grep -q 'stroke="#191970"' "$OUT/geom2d_smoke.svg"

# Parse SVG as XML and check no placeholder markers leak through.
for f in "$OUT"/*.svg; do
  if has_cmd python3; then
    python3 - "$f" <<'PY' || fail=1
import sys, xml.etree.ElementTree as ET
p = sys.argv[1]
t = ET.parse(p)
root = t.getroot()
assert root.tag.endswith('svg'), p
assert not any('MICROPOST-LABEL' in v for v in root.attrib.values()), p
data = open(p, encoding='utf-8').read()
assert '<path' in data or '<line' in data or '<rect' in data, p + ' has no drawing'
PY
  fi
done

# PostScript headers and end markers.
for f in "$OUT"/*.ps; do
  check grep -q '^%!PS-Adobe' "$f"
  check grep -q '^%%BoundingBox:' "$f"
  check grep -q '^%%EOF' "$f"
done

# The combined figure must differ from a plain formula and be larger than a
# trivial placeholder: ensure the MicroTeX label paths are in the SVG.
check test -s "$OUT/venn.svg"
check grep -q 'stroke-width' "$OUT/venn.svg"
# MicroTeX colours come out as hex fills; MetaPost geometry uses strokes.
check grep -q 'fill="#000000"' "$OUT/venn.svg"

# If renderers are available, rasterise and check the images are not blank.
if has_cmd rsvg-convert; then
  for f in "$OUT"/*.svg; do
    png="${f%.svg}.png"
    rsvg-convert --background-color white "$f" -o "$png" || { echo "FAIL: rsvg $f" >&2; fail=1; continue; }
    if has_cmd magick; then
      stddev="$(magick "$png" -colorspace gray -format '%[fx:standard_deviation]' info:)"
      python3 - "$stddev" "$f" <<'PY' || fail=1
import sys
sd = float(sys.argv[1]); assert sd > 0.01, f"{sys.argv[2]} looks blank (stddev={sd})"
PY
    fi
  done
fi
if has_cmd gs; then
  for f in "$OUT"/*.ps; do
    png="${f%.ps}_ps.png"
    gs -q -dSAFER -dBATCH -dNOPAUSE -dEPSCrop -sDEVICE=png16m -r72 -sOutputFile="$png" "$f" \
      || { echo "FAIL: gs $f" >&2; fail=1; continue; }
    check test -s "$png"
  done
fi

# Error handling: bad MetaPost and bad TeX must fail cleanly, not crash.
if "$CLI" mp "$EX/does-not-exist.mp" "$OUT/nope.svg" >/dev/null 2>&1; then
  echo "FAIL: missing input accepted" >&2; fail=1
fi
printf 'beginfig(1); draw (0,0)--(1,' > "$OUT/bad.mp"
if "$CLI" mp "$OUT/bad.mp" "$OUT/bad.svg" >/dev/null 2>"$OUT/bad.err"; then
  echo "FAIL: broken MetaPost accepted" >&2; fail=1
else
  check test -s "$OUT/bad.err"
fi

if [ "$fail" -eq 0 ]; then
  echo "all micropost smoke tests passed"
else
  echo "some micropost tests FAILED" >&2
fi
exit "$fail"
