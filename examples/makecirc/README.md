# makecirc examples

Examples for the adapted **makecirc 1.1** circuit-diagram library. They use
the embedded `makecirc.mp` and the MicroPost `latex.mp` shim, so no LaTeX and
no external files are needed. Labels are typeset by MicroTeX.

```sh
make makecirc       # render all 19 to build/examples/makecirc/**/*.svg
make makecirc-test  # render + validate all of them (also in ctest)
./build/micropost-cli figure examples/makecirc/01-rc-circuit.mp rc.svg
```

## Contents (19 files)

The 17 circuits from makecirc's `ejemplos.mp`, split into individual files:

| File | Circuit |
|------|---------|
| `01-rc-circuit.mp` | AC source, resistor and capacitor with mesh current |
| `02-rl-circuit.mp` | AC source, resistor and inductor |
| `03-rlc-circuit.mp` | series RLC circuit |
| `04-parallel-rc-network.mp` | resistor/inductor/RC network |
| `05-diode-impedance.mp` | diode with load impedance |
| `06-transformer-rectifier.mp` | transformer, two diodes, load, mesh current |
| `07-diode-bridge.mp` | four-diode bridge |
| `08-two-mesh-network.mp` | coupled two-mesh network with voltages |
| `09-rheostat-transformer-meters.mp` | rheostat, transformer, three meters |
| `10-generator-circuit.mp` | generator, field and load resistors |
| `11-generator-labeled.mp` | generator circuit with labels |
| `12-two-mesh-voltages.mp` | two-mesh network with `ctext` voltage arrows |
| `13-rheostat-mesh.mp` | rheostat in a two-mesh circuit |
| `14-pnp-transistor.mp` | PNP transistor bias circuit |
| `15-rectifier-filter.mp` | rectifier with electrolytic filter capacitor |
| `16-transformer-rectifier-2.mp` | second transformer/rectifier circuit |
| `17-three-phase-inductors.mp` | three-phase inductors |

Two additional examples:

- `18-transformer-labels.mp` — the transformer-with-annotations figure from
  the makecirc manual (`puttext`, `ctext`, `witharrow`).
- `19-micropost-showcase.mp` — MicroPost showcase: RC series circuit using
  `\modarg{220}{30}` and `10\kohm` in component labels, plus a MicroTeX
  `textext()` formula caption (`\tau = RC`, transfer magnitude).

All component labels (including rotated ones), arrow text, `puttext` and
`ctext` annotations render as vector MicroTeX outlines. Both SVG and
PostScript output work:

```sh
./build/micropost-cli figure --format ps examples/makecirc/06-transformer-rectifier.mp out.ps
```
