#!/usr/bin/env bash
# Load the dynamic module in batch Emacs, run the entry points and the ERT
# preview-library tests.
set -eu
EMACS="${1:?usage: test_emacs.sh EMACS ROOT MODULE}"
ROOT="${2:?}"
MODULE="${3:?}"
export MICROPOST_MODULE="$MODULE"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/micropost-emacs.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export XDG_CACHE_HOME="$TMP/cache"
export MICROPOST_TEST_OUT="$TMP/out.svg"

"$EMACS" --batch -Q -l "$ROOT/emacs/micropost.el" --eval '
(progn
  (unless (stringp (micropost-version)) (error "version is not a string"))
  (let ((s (micropost-render "\\int_0^1 x^2\\,dx=\\frac{1}{3}" "tex" "svg" 24)))
    (unless (and (string-prefix-p "<svg" s) (> (length s) 1000))
      (error "tex svg looks wrong")))
  (let ((s (micropost-render "\\int_0^1 x^2\\,dx=\\frac{1}{3}" "tex" "svg" 24 "math" t nil "#ffffff")))
    (unless (and (string-prefix-p "<svg" s) (string-match-p "#ffffff" s))
      (error "tex svg with options looks wrong")))
  (let ((s (micropost-render "beginfig(1); draw fullcircle scaled 1cm; label(btex $x^2$ etex, origin); endfig; end;" "figure" "svg")))
    (unless (and (string-prefix-p "<svg" s) (string-match-p "stroke=" s))
      (error "figure svg looks wrong")))
  (let ((s (micropost-render "beginfig(1); draw (0,0)--(1cm,0); endfig; end;" "mp" "ps")))
    (unless (and (string-prefix-p "%!PS" s) (string-match-p "%%BoundingBox:" s))
      (error "mp ps looks wrong")))
  (let ((f (micropost-render-to-file "a^2+b^2=c^2" "tex" (getenv "MICROPOST_TEST_OUT"))))
    (unless (file-exists-p f) (error "output file missing")))
  (princ "emacs module smoke test passed\n"))'

"$EMACS" --batch -Q -l "$ROOT/emacs/micropost.el" \
  -l "$ROOT/tests/test_emacs_preview.el" \
  -f ert-run-tests-batch-and-exit
