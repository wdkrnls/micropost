# automata.mp examples

Examples for Gabriele Puppis's **automata.mp 0.3** (MetaPost macros for
finite-state machines, labelled graphs and trees; LaTeX Project Public
License — see `resources/metapost/LICENSE.automata`). `automata.mp` is copied
unmodified from `~/Projects/automata`.

```sh
make automata       # render all 10 examples into build/examples/automata/
make automata-test  # render + validate all of them (also ctest -R automata)
./build/micropost-cli figure examples/automata/03-nfa-three-states.mp out.svg
```

## Contents (10 files)

| File | Shows |
|------|-------|
| `01-upstream-example.mp` | the upstream `example.mp` (7×10 node grid, mixed node shapes, arrows, loops, enclosure, `verbatimtex` preamble) |
| `02-dfa-even-ones.mp` | 2-state DFA for binary strings with an even number of 1s: loops, curved transitions, double-bordered accepting state |
| `03-nfa-three-states.mp` | 3-state NFA with incoming arrow, dashed and bold transitions, loops |
| `04-node-shapes.mp` | node shapes: circle, boxed, fixedbox, roundbox, roundfixedbox, diamond and four triangle orientations |
| `05-node-styles.mp` | node borders (solid, bold, dashed, double) and fillings (solid, left half, right half) with colours |
| `06-arrow-styles.mp` | arrow styles: solid, bold, dashed, bold-dashed along a chain |
| `07-tree-binary.mp` | `tree.t(3,2)` binary-tree layout with parent/child arrows |
| `08-labeled-graph.mp` | arbitrary `put` graph with curved edges, edge labels and an `enclose`d subset |
| `09-incoming-outgoing.mp` | `incoming`/`outgoing` start/finish arrows and a loop |
| `10-micropost-showcase.mp` | DFA for binary strings ending in `01`, with a MicroTeX `textext()` caption |

All node and edge labels in the examples are `btex ... etex` expressions and
are therefore typeset by MicroTeX. The upstream example's `verbatimtex ...
etex` LaTeX preamble is stripped by MicroPost (MicroTeX supplies its own
packages), which is why `01-upstream-example.mp` works unmodified without
external LaTeX.

Features exercised: `matrix`, `tree`, `put`, `node` (shapes, borders,
fillings), `arrow` (styles), `loop`, `incoming`, `outgoing`, `enclose`,
`thelabel`-based labels, and MicroTeX captions.

Both `make automata` output SVGs and `--format ps` output work; the test
script checks that every output parses as SVG with drawing content.
