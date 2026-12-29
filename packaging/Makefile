# Makefile for an installed MicroPost Emacs package.
#
#   make              configure and build the dynamic module
#   make emacs        same (used by micropost.el for on-first-use builds)
#   make clean        remove build/ and the copied module
#   make install      install micropost.el and the built module under PREFIX
#
# Useful variables:
#   make EMACS_INCLUDE=/path/to/emacs/include
#   make CMAKE_FLAGS='-DCMAKE_PREFIX_PATH=/path/to/profile'
#   make PREFIX=$HOME/.local

EMACS ?= emacs
CMAKE ?= cmake
JOBS ?= $(shell nproc 2>/dev/null || echo 4)
BUILD_DIR ?= build
PREFIX ?= $(HOME)/.local
DESTDIR ?=
LISPDIR = $(DESTDIR)$(PREFIX)/share/emacs/site-lisp/micropost

VERSION := $(shell sed -n 's/^;; Version: //p' micropost.el | head -1)
MODULE_SUFFIX := $(shell $(EMACS) -Q --batch --eval '(princ module-file-suffix)' 2>/dev/null)
ifeq ($(strip $(MODULE_SUFFIX)),)
MODULE_SUFFIX := .so
endif
MODULE := micropost-module$(MODULE_SUFFIX)

# Locate emacs-module.h.  Under Guix, C_INCLUDE_PATH and
# GUIX_ENVIRONMENT/include are checked; override with EMACS_INCLUDE.
EMACS_INCLUDE ?= $(shell \
  for d in $$(printf '%s' "$$C_INCLUDE_PATH" | tr ':' ' ') \
           /usr/include /usr/local/include /usr/include/emacs \
           /opt/homebrew/include "$$HOME/include" \
           "$$GUIX_ENVIRONMENT/include"; do \
    [ -n "$$d" ] && [ -f "$$d/emacs-module.h" ] && { echo "$$d"; break; }; \
  done)

CMAKE_FLAGS ?=
ifneq ($(strip $(GUIX_ENVIRONMENT)),)
CMAKE_FLAGS += -DCMAKE_PREFIX_PATH="$(GUIX_ENVIRONMENT)"
endif
ifneq ($(strip $(EMACS_INCLUDE)),)
CMAKE_FLAGS += -DEMACS_MODULE_INCLUDE_DIR="$(EMACS_INCLUDE)"
endif
CMAKE_FLAGS += -DEMACS_MODULE_SUFFIX="$(MODULE_SUFFIX)"

CMAKE_CONFIGURE = $(CMAKE) -S . -B $(BUILD_DIR) \
  -DCMAKE_BUILD_TYPE=Release \
  -DMICROPOST_BUILD_CLI=OFF \
  -DMICROPOST_BUILD_TESTS=OFF \
  $(CMAKE_FLAGS)

.PHONY: all emacs module clean install

all: module

emacs: module

module:
	$(CMAKE_CONFIGURE)
	$(CMAKE) --build $(BUILD_DIR) --target micropost-emacs-module -j $(JOBS)
	cp $(BUILD_DIR)/micropost-module$(MODULE_SUFFIX) $(MODULE)

clean:
	rm -rf $(BUILD_DIR) $(MODULE)

install: module
	install -d $(LISPDIR)
	install -m 644 micropost.el micropost-pkg.el $(LISPDIR)/
	install -m 755 $(MODULE) $(LISPDIR)/
