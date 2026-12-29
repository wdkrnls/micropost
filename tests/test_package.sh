#!/usr/bin/env bash
# Install the built package tarball into a clean Emacs package directory and
# exercise both the dynamic module (built on first use) and the previews.
# usage: test_package.sh PACKAGE.tar
set -eu
TAR="${1:?usage: test_package.sh PACKAGE.tar}"
TAR="$(cd "$(dirname "$TAR")" && pwd)/$(basename "$TAR")"
EMACS="${EMACS:-emacs}"
TMP="$(mktemp -d "${TMPDIR:-/tmp}/micropost-package.XXXXXX")"
trap 'rm -rf "$TMP"' EXIT
export XDG_CACHE_HOME="$TMP/cache"
export MICROPOST_TEST_ELPA="$TMP/elpa"
export MICROPOST_TEST_TAR="$TAR"
mkdir -p "$MICROPOST_TEST_ELPA"

"$EMACS" -Q --batch --eval '
(progn
  (require (quote package))
  (setq package-user-dir (getenv "MICROPOST_TEST_ELPA"))
  (setq package-check-signature nil)
  (package-initialize)
  (package-install-file (getenv "MICROPOST_TEST_TAR"))
  (princ (format "installed %s\n" (getenv "MICROPOST_TEST_TAR"))))'

"$EMACS" -Q --batch --eval '
(progn
  (require (quote package))
  (setq package-user-dir (getenv "MICROPOST_TEST_ELPA"))
  (setq package-check-signature nil)
  (package-initialize)
  (require (quote micropost))
  (unless (stringp (micropost-version))
    (error "micropost-version failed"))
  (let ((svg (micropost-render "x^2+y^2" "tex" "svg" 20)))
    (unless (and (string-prefix-p "<svg" svg) (> (length svg) 1000))
      (error "module render looks wrong")))
  (with-temp-buffer
    (insert "Inline $x^2$ test")
    (let ((n (mp-tex-preview-all)))
      (unless (= n 1)
        (error "expected one preview, got %S" n))))
  (princ "package test passed\n"))'
