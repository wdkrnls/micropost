#!/usr/bin/env bash
# Render and check byrne.mp figures and inline figure lines.
# usage: run_byrne_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]
set -u
CLI_ARG="${1:?usage: run_byrne_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]}"
DIR_ARG="${2:?}"
OUT_ARG="${3:-}"
CLI="$(cd "$(dirname "$CLI_ARG")" && pwd)/$(basename "$CLI_ARG")"
DIR="$(cd "$DIR_ARG" && pwd)"
if [ -n "$OUT_ARG" ]; then
  mkdir -p "$OUT_ARG"
  OUT="$(cd "$OUT_ARG" && pwd)"
else
  OUT="$(mktemp -d "${TMPDIR:-/tmp}/micropost-byrne.XXXXXX")"
  trap 'rm -rf "$OUT"' EXIT
fi
if command -v python3 >/dev/null 2>&1; then CHECK_XML=1; else CHECK_XML=0; fi

fail=0
fig_ok=0
fig_fail=0
while IFS= read -r f; do
  base="$(basename "$f" .mp)"
  out="$OUT/figures/$base.svg"
  mkdir -p "$(dirname "$out")"
  err="$OUT/figures/$base.err"
  if "$CLI" figure "$f" "$out" >/dev/null 2>"$err" && [ -s "$out" ]; then
    if [ "$CHECK_XML" = 1 ]; then
      if ! python3 - "$out" <<'PY'
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
assert root.tag.endswith('svg'), sys.argv[1]
assert len(list(root.iter())) > 2, sys.argv[1]
PY
      then
        echo "FAIL (invalid SVG): figures/$base.mp" >&2
        fig_fail=$((fig_fail + 1))
        fail=1
        continue
      fi
    fi
    rm -f "$err"
    fig_ok=$((fig_ok + 1))
  else
    echo "FAIL: figures/$base.mp did not render" >&2
    grep -m1 -E '^! |^micropost-cli:' "$err" >&2 || true
    fig_fail=$((fig_fail + 1))
    fail=1
  fi
done < <(find "$DIR/figures" -maxdepth 1 -name '*.mp' | sort)

inline_ok=0
inline_fail=0
while IFS= read -r d; do
  d="${d%/}"
  name="$(basename "$d")"
  [ -f "$d/setup.mp" ] || continue
  [ -f "$d/figs.txt" ] || continue
  [ -f "$d/line.tex" ] || continue
  out="$OUT/inline-$name.svg"
  err="$OUT/inline-$name.err"
  args=(--size 24 --setup "$d/setup.mp")
  if [ -f "$d/scale.txt" ]; then
    args+=(--scale "$(tr -d '[:space:]' < "$d/scale.txt")")
  fi
  while read -r nm file; do
    case "$nm" in ""|\#*) continue ;; esac
    args+=(--fig "$nm=$d/$file")
  done < "$d/figs.txt"
  if "$CLI" line "${args[@]}" "$d/line.tex" "$out" >/dev/null 2>"$err" && [ -s "$out" ]; then
    if [ "$CHECK_XML" = 1 ]; then
      okcheck=1
      python3 - "$out" <<'PY' || okcheck=0
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
assert root.tag.endswith('svg'), sys.argv[1]
assert len(list(root.iter())) > 5, sys.argv[1]
PY
      if [ "$okcheck" = 1 ]; then
        expected="$(grep -o '\\mpfig{' "$d/line.tex" | wc -l | tr -d '[:space:]')"
        actual="$(grep -o '<svg x="0" y="0"' "$out" | wc -l | tr -d '[:space:]')"
        if [ "$expected" != "$actual" ]; then
          echo "FAIL: inline/$name: $expected inline references but $actual embedded figures" >&2
          inline_fail=$((inline_fail + 1))
          fail=1
          continue
        fi
      else
        echo "FAIL (invalid SVG): inline/$name" >&2
        inline_fail=$((inline_fail + 1))
        fail=1
        continue
      fi
    fi
    rm -f "$err"
    inline_ok=$((inline_ok + 1))
  else
    echo "FAIL: inline/$name did not render" >&2
    grep -m1 -E '^! |^micropost-cli:' "$err" >&2 || true
    inline_fail=$((inline_fail + 1))
    fail=1
  fi
done < <(find "$DIR/inline" -mindepth 1 -maxdepth 1 -type d | sort)

echo "$fig_ok byrne figures and $inline_ok inline figure lines rendered, $((fig_fail + inline_fail)) failed"
[ "$fail" -eq 0 ]
