#!/usr/bin/env bash
# Render every curated mcf2graph example, reporting any failure.
# usage: run_mcf2graph_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]
set -u
CLI="${1:?usage: run_mcf2graph_tests.sh CLI EXAMPLES_DIR [OUTPUT_DIR]}"
DIR="${2:?}"
OUT="${3:-$(mktemp -d "${TMPDIR:-/tmp}/micropost-mcf2graph.XXXXXX")}"
CHECK_XML=0
if [ -z "${3:-}" ]; then
  trap 'rm -rf "$OUT"' EXIT
fi
if command -v python3 >/dev/null 2>&1; then CHECK_XML=1; fi

mkdir -p "$OUT"
ok=0
fail=0
while IFS= read -r f; do
  rel="${f#"$DIR"/}"
  out="$OUT/${rel%.mp}.svg"
  mkdir -p "$(dirname "$out")"
  err="${out%.svg}.err"
  if "$CLI" figure "$f" "$out" >/dev/null 2>"$err" && [ -s "$out" ]; then
    if [ "$CHECK_XML" = 1 ]; then
      if ! python3 - "$out" <<'PY'
import sys, xml.etree.ElementTree as ET
root = ET.parse(sys.argv[1]).getroot()
assert root.tag.endswith('svg'), sys.argv[1]
assert len(list(root.iter())) > 1, sys.argv[1]
PY
      then
        echo "FAIL (invalid SVG): $rel" >&2
        fail=$((fail + 1))
        continue
      fi
    fi
    rm -f "$err"
    ok=$((ok + 1))
  else
    echo "FAIL: $rel" >&2
    grep -m1 -E '^! |^micropost-cli:' "$err" >&2 || true
    fail=$((fail + 1))
  fi
done < <(find "$DIR" -name '*.mp' | sort)

echo "$ok mcf2graph examples rendered, $fail failed"
[ "$fail" -eq 0 ]
