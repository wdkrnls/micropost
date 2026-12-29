# Emacs dynamic module

`micropost-module.c` is a starter module built on the C API. It exposes:

- `(micropost-version)`
- `(micropost-init &optional RES)` — usually not needed; `micropost-render` initializes lazily from embedded resources.
- `(micropost-shutdown)`
- `(micropost-render INPUT KIND &optional FORMAT SIZE)` — returns the SVG or PostScript as a string.
  `KIND` is `"tex"`, `"mp"` or `"figure"`. `FORMAT` is `"svg"` (default) or `"ps"`.
  `SIZE` is the MicroTeX font size in px (for `"tex"`) or the label size in pt (for `"mp"`/`"figure"`).

`micropost.el` loads it and adds `micropost-render-to-file` and
`micropost-render-to-buffer`.

## Build and try

```sh
cmake -S . -B build
cmake --build build --target micropost-emacs-module -j

MICROPOST_MODULE=$PWD/build/micropost-module.so \
  emacs --batch -Q -l emacs/micropost.el \
  --eval '(progn
            (with-temp-file "/tmp/test.svg"
              (set-buffer-multibyte nil)
              (insert (micropost-render "\\int_0^1 x^2\\,dx = \\frac{1}{3}" "tex" "svg" 24)))
            (message "wrote /tmp/test.svg"))'
```

`ctest` runs this `.so` through `tests/test_emacs.sh` when Emacs is found
at configure time.

For a combined figure:

```elisp
(micropost-render
 "beginfig(1); draw fullcircle scaled 2cm; label(btex $x^2+y^2=r^2$ etex, origin); endfig; end."
 "figure" "svg")
```

The module links `libmicropost.a` statically (which in turn contains
MicroTeX, mplib and the embedded resources), so the resulting
`micropost-module.so` has no MicroPost runtime dependencies beyond the system
libraries (FreeType, zlib, libpng).

## Next steps for the Emacs package

The starter intentionally stops at strings. A real package can:

- cache rendered SVGs and create `svg` images for `display` overlays,
- offer an Org #+BEGIN_SRC block or a minor mode for `.mp` buffers,
- render asynchronously in a subprocess or with a timer for large figures,
- map `micropost-last-error` messages into `user-error`.
