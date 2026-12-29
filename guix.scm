;; guix.scm -- environment for building MicroPost and its Emacs module.
;; Use with: guix shell -m guix.scm
(specifications->manifest
 '("cmake" "gcc-toolchain" "make" "pkg-config"
   "freetype" "zlib" "libpng" "emacs"))
