#!/usr/bin/env bash
# Render every curated automata.mp example, reporting any failure.
# usage: run_automata_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]
set -u
CLI_ARG="${1:?usage: run_automata_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]}"
DIR_ARG="${2:?}"
OUT_ARG="${3:-}"
CLI="$(cd "$(dirname "$CLI_ARG")" && pwd)/$(basename "$CLI_ARG")"
DIR="$(cd "$DIR_ARG" && pwd)"
if [ -n "$OUT_ARG" ]; then
  mkdir -p "$OUT_ARG"
  OUT="$(cd "$OUT_ARG" && pwd)"
else
  OUT="$(mktemp -d "${TMPDIR:-/tmp}/micropost-automata.XXXXXX")"
  trap 'rm -rf "$OUT"' EXIT
fi
if command -v python3 >/dev/null 2>&1; then CHECK_XML=1; else CHECK_XML=0; fi

fail=0
ok=0
while IFS= read -r f; do
  base="$(basename "$f" .mp)"
  out="$OUT/$base.svg"
  err="$OUT/$base.err"
  if "$CLI" figure "$f" "$out" >/dev/null 2>"$err" && [ -s "$out" ]; then
    if [ "$CHECK_XML" = 1 ]; then
      if ! python3 - "$out" <<'PY'
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
assert root.tag.endswith('svg'), sys.argv[1]
assert len(list(root.iter())) > 2, sys.argv[1]
PY
      then
        echo "FAIL (invalid SVG): $base.mp" >&2
        fail=$((fail + 1))
        continue
      fi
    fi
    rm -f "$err"
    ok=$((ok + 1))
  else
    echo "FAIL: $base.mp did not render" >&2
    grep -m1 -E '^! |^micropost-cli:' "$err" >&2 || true
    fail=$((fail + 1))
  fi
done < <(find "$DIR" -maxdepth 1 -name '*.mp' | sort)

echo "$ok automata examples rendered, $fail failed"
[ "$fail" -eq 0 ]
