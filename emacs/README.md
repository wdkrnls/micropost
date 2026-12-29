# Emacs dynamic module and `mp-` inline math previews

`micropost-module.c` exposes the MicroPost C API to Emacs, and
`micropost.el` builds a self-contained inline TeX preview library on top of
it. Everything runs in-process through the dynamic module: there is **no
Node.js, npm, TeX Live, MathJax, or external process** involved.

## Installing as an Emacs package

From the MicroPost repository:

```sh
make dist                       # -> micropost-0.1.0.tar
```

Install the tarball with `M-x package-install-file` (or `package-install-file`
in batch Emacs).  The installed package contains `micropost.el`,
`micropost-pkg.el`, the dynamic-module source, the CMake project and a
package-local `Makefile`.  On first use of `micropost-render` /
`micropost-version` / an `mp-` preview command, `micropost.el` builds the
module if it is missing or stale, then loads it.  Build output is collected
in `*micropost-build*`; the module is built with `micropost-build-command`
(default `"make emacs"`).  The same mechanism supports a Guix shell:

```sh
guix shell -m guix.scm
make dist
```

The package Makefile checks `C_INCLUDE_PATH`, `GUIX_ENVIRONMENT/include` and
common system directories for `emacs-module.h`, and passes
`GUIX_ENVIRONMENT` as `CMAKE_PREFIX_PATH` when present.  Override with
`EMACS_INCLUDE=/path/to/include` if needed.

For developing directly in the checkout:

```sh
make emacs          # -> build/micropost-module.so
```

Load `emacs/micropost.el` and point it at the module (the default looks next
to the `.el` file, or at `$MICROPOST_MODULE`):

```elisp
(add-to-list 'load-path "/path/to/micropost/emacs")
(setq micropost-module "/path/to/micropost/build/micropost-module.so")
(require 'micropost)
```

The module also returns raw graphics:

```elisp
(micropost-version)

;; Render TeX, MetaPost ("mp") or a MicroPost figure ("figure") to SVG/PS.
(micropost-render INPUT KIND &optional FORMAT SIZE
                  MODE DISPLAY WIDTH BACKGROUND)
```

- `KIND` is `"tex"`, `"mp"` or `"figure"`.
- `FORMAT` is `"svg"` (default) or `"ps"`.
- `SIZE` is the MicroTeX font size in px, or the label size in pt for
  MetaPost/figure.
- TeX layout arguments: `MODE` is `"math"` (default), `"mixed"` or
  `"document"`; `DISPLAY` non-nil selects display style; `WIDTH` is the wrap
  width in pixels; `BACKGROUND` is a colour string such as `"#ffffff"`.

The Lisp helpers `micropost-render-to-file` and `micropost-render-to-buffer`
remain available as convenience wrappers.

## Inline TeX preview commands

All preview functionality uses the `mp-` prefix. The canonical command names
are:

| Command | Action |
|---|---|
| `mp-tex-preview-all` | Preview every math snippet in the buffer |
| `mp-tex-preview-region` | Preview math snippets in the active region |
| `mp-tex-preview-at-point` | Preview the math snippet containing point |
| `mp-tex-preview-clear-all` | Remove all previews in the buffer |
| `mp-tex-preview-clear-region` | Remove previews intersecting the region |
| `mp-tex-preview-clear-at-point` | Remove the preview at point |
| `mp-tex-preview-increment-scale` | Enlarge preview at point (`N` steps) |
| `mp-tex-preview-decrement-scale` | Shrink preview at point (`N` steps) |
| `mp-tex-preview-increment-scale-in-region` | Enlarge previews in the region |
| `mp-tex-preview-decrement-scale-in-region` | Shrink previews in the region |
| `mp-tex-preview-increment-scale-everywhere` | Enlarge all previews in buffer |
| `mp-tex-preview-decrement-scale-everywhere` | Shrink all previews in buffer |
| `mp-tex-preview-copy-svg` | Copy the preview's SVG string to the kill ring |
| `mp-svg-overlay-line-at-point` | Overlay an SVG file over the current line |
| `mp-svg-overlay-line-clear-all` | Remove all full-line SVG overlays in the buffer |
| `mp-svg-overlay-line-clear-region` | Remove full-line SVG overlays in the region |
| `mp-svg-overlay-line-clear-at-point` | Remove full-line SVG overlay at point |

Shorter `mp-preview-*` aliases are also defined for all of the above,
including `mp-preview-all`, `mp-preview-region`, `mp-preview-at-point`,
`mp-preview-clear-*`, `mp-preview-increment-scale-at-point`,
`mp-preview-decrement-scale-at-point`,
`mp-preview-increment-scale-in-region`,
`mp-preview-decrement-scale-in-region`,
`mp-preview-increment-scale-everywhere`,
`mp-preview-decrement-scale-everywhere`, and `mp-preview-copy-svg`.
`mp-tex-preview-increment-scale-at-point` /
`mp-tex-preview-decrement-scale-at-point` are aliases for the at-point scale
commands as well.

Typical use in a `.tex`, `.org`, `.md` or plain-text buffer:

```elisp
(global-set-key (kbd "C-c p a") #'mp-tex-preview-all)
(global-set-key (kbd "C-c p r") #'mp-tex-preview-region)
(global-set-key (kbd "C-c p p") #'mp-tex-preview-at-point)
(global-set-key (kbd "C-c p c") #'mp-tex-preview-clear-all)
```

### Full-line SVG overlays

`mp-svg-overlay-line-at-point` overlays an existing SVG file over the current
line by replacing its text with an image, leaving the buffer text untouched.
The file is resolved in one of two ways:

- If `mp-svg-overlay-line-file-function` is non-nil, it is called with no
  arguments at point and should return an SVG file name (a string value in
  that variable is also accepted). Returning nil falls back to prompting.
- Otherwise a file name is read with `completing-read` using Emacs's
  `completion-file-name-table`: directories are shown and can be entered
  with TAB to explore the file system (including `..`, absolute paths and
  `~`), directory selections continue the prompt inside that directory, and
  non-directory candidates are filtered to `.svg` files.

`mp-svg-overlay-line-trim` is a dotted pair `(LEFT . RIGHT)` of integer
character counts to leave uncovered at the beginning and end of the line.
The default `(0 . 0)` masks the entire line. The image is scaled uniformly
to fit the buffer's `fill-column` width (minus any trimmed columns), so its
aspect ratio is preserved and it still works on short lines — even when the
trim pair is longer than the line, the overlay covers at least one character
instead of signalling an error. For example:

```elisp
(let ((mp-svg-overlay-line-file-function
       (lambda () (concat (file-name-sans-extension buffer-file-name) ".svg")))
      (mp-svg-overlay-line-trim '(4 . 2)))
  (mp-svg-overlay-line-at-point))
```

Calling the command on a line that already has preview overlays replaces
them. The resulting overlay uses the same `mp-tex-preview` category, so
`mp-tex-preview-clear-*`, scale commands, and `mp-tex-preview-copy-svg` work
on line SVG overlays too. `mp-tex-preview-scale` multiplies the fill-column
fit scale; the overlay's own scale can then be adjusted with the scale
commands.

The line-specific clear commands remove only full-line SVG overlays and
leave TeX math previews alone:

- `mp-svg-overlay-line-clear-all`
- `mp-svg-overlay-line-clear-region`
- `mp-svg-overlay-line-clear-at-point`

### Supported TeX markers and environments

By default the previewer scans for:

- Inline math: `$...$` and `\(...\)`
- Display math: `$$...$$` and `\[...\]`
- Environments: `equation`, `equation*`, `align`, `align*`, `alignat`,
  `alignat*`, `flalign`, `flalign*`, `gather`, `gather*`, `multline`,
  `multline*`, `eqnarray`, `eqnarray*`, `displaymath`, `split`, and inline
  `math`.
- Escaped delimiters such as `\$` and math starting inside a `%` line
  comment are skipped. `\begin{...}...\end{...}` blocks keep their environment
  when passed to MicroTeX; plain delimiter snippets are stripped of their
  outer marks before rendering. Multi-line snippets have line breaks
  normalised to spaces before MicroTeX layout.

The delimiter and environment lists are customizable through
`mp-tex-preview-inline-delimiters`, `mp-tex-preview-display-delimiters`,
`mp-tex-preview-inline-environments`, `mp-tex-preview-display-environments`
and `mp-tex-preview-ignore-comments`.

MicroTeX's built-in LaTeX support handles fractions, roots, matrices, cases,
align/aligned environments, `\text`, colours, `tikzcd` diagrams, and most
standard math commands without a TeX installation.

### Previews and overlays

Each match gets an Emacs overlay with the rendered SVG as its `display`
image; the underlying TeX remains in the buffer, so editing, saving, and
searching are unaffected. Previews are idempotent (calling
`mp-tex-preview-all` again does not duplicate existing previews), evaporate
when their text is deleted, and have a keymap active when point is on the
image:

| Key | Command |
|---|---|
| `DEL`, `Backspace`, `SPC`, `RET`, `mouse-1` | `mp-tex-preview-clear-at-point` |
| `C-DEL`, `C-Backspace`, `C-mouse-1` | `mp-tex-preview-clear-all` |
| `+`, `p` | `mp-tex-preview-increment-scale` |
| `-`, `n` | `mp-tex-preview-decrement-scale` |
| `C-RET`, `C-SPC` | `mp-tex-preview-copy-svg` |

Useful customization options:

- `mp-tex-preview-scale` (default `1.0`) — default scale for new previews.
- `mp-tex-preview-scale-increment` (default `0.1`) — step for scale commands.
- `mp-tex-preview-min-scale` (default `0.1`) — lower bound.
- `mp-tex-preview-font-size` (default nil = automatic buffer font height,
  fallback 20 px in batch) — MicroTeX font size.
- `mp-tex-preview-ascent` (default `center`).
- `mp-tex-preview-margin` (default nil).
- `mp-tex-preview-foreground` (default nil = buffer default foreground;
  SVG black glyphs are recoloured to match light/dark themes).
- `mp-tex-preview-background` (default nil = transparent, or `auto` for the
  buffer background, or a `#rrggbb` string).
- `mp-tex-preview-last-error` — last render error, if any.

If MicroTeX cannot parse a snippet, the error is reported via `message` and
that snippet is skipped without stopping the rest of the scan.

## Tests

`ctest --test-dir build -R emacs --output-on-failure` (or running
`tests/test_emacs.sh` directly) loads the module in batch Emacs, exercises the
module entry points and options, and runs the ERT suite in
`tests/test_emacs_preview.el` (10 tests) covering scanning, rendering,
overlays, at-point/region/all previewing, clear variants, scale commands and
aliases, SVG copying, theme colours, module options, and full-line SVG
overlays (finder function, completing-read prompt with directory navigation,
trimming, replacement, fill-column scaling/aspect handling, short lines, and
line-specific clear commands).

The module links `libmicropost.a` statically (which in turn contains
MicroTeX, mplib and the embedded resources), so `micropost-module.so` has no
MicroPost runtime dependencies beyond the system libraries (FreeType, zlib,
libpng).
