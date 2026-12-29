# MicroPost -- a small Make front end over the CMake build.
#
#   make              configure (if needed) and build everything
#   make test         build and run the test suite
#   make examples     render the basic example figures into build/examples/
#   make figures      render every example figure into build/examples/
#   make sample       render the built-in demo figure to build/sample.svg
#   make emacs        build the Emacs dynamic module
#   make dist         build an installable Emacs package tarball
#   make install      install site-lisp files under $(PREFIX)
#   make package-test install the tarball in clean Emacs and render
#   make clean        remove the build directory
#
# Useful variables:
#   make BUILD_DIR=build-debug BUILD_TYPE=Debug
#   make CMAKE_FLAGS='-DMICROPOST_BUILD_TESTS=OFF'
#   make JOBS=8

BUILD_DIR   ?= build
BUILD_TYPE  ?= Release
CMAKE       ?= cmake
JOBS        ?= $(shell nproc 2>/dev/null || echo 4)
CMAKE_FLAGS ?=
EMACS       ?= emacs
PREFIX      ?= $(HOME)/.local
DESTDIR     ?=
LISPDIR      = $(DESTDIR)$(PREFIX)/share/emacs/site-lisp/micropost

VERSION     := $(shell sed -n 's/^;; Version: //p' emacs/micropost.el | head -1)
PKGNAME     := micropost-$(VERSION)
PKG_TAR     := $(PKGNAME).tar
MODULE_SUFFIX := $(shell $(EMACS) -Q --batch --eval '(princ module-file-suffix)' 2>/dev/null)
ifeq ($(strip $(MODULE_SUFFIX)),)
MODULE_SUFFIX := .so
endif

# Under a Guix shell, C_INCLUDE_PATH and GUIX_ENVIRONMENT point at the
# profile; pass them through to CMake.  Override with EMACS_INCLUDE.
EMACS_INCLUDE ?= $(shell \
  for d in $$(printf '%s' "$$C_INCLUDE_PATH" | tr ':' ' ') \
           /usr/include /usr/local/include /usr/include/emacs \
           /opt/homebrew/include "$$HOME/include" \
           "$$GUIX_ENVIRONMENT/include"; do \
    [ -n "$$d" ] && [ -f "$$d/emacs-module.h" ] && { echo "$$d"; break; }; \
  done)
ifneq ($(strip $(GUIX_ENVIRONMENT)),)
CMAKE_FLAGS += -DCMAKE_PREFIX_PATH="$(GUIX_ENVIRONMENT)"
endif
ifneq ($(strip $(EMACS_INCLUDE)),)
CMAKE_FLAGS += -DEMACS_MODULE_INCLUDE_DIR="$(EMACS_INCLUDE)"
endif

CMAKE_CONFIGURE = $(CMAKE) -S $(CURDIR) -B $(BUILD_DIR) \
                  -DCMAKE_BUILD_TYPE=$(BUILD_TYPE) $(CMAKE_FLAGS)
CMAKE_BUILD     = $(CMAKE) --build $(BUILD_DIR) -j $(JOBS)
EXAMPLES_DIR    = $(BUILD_DIR)/examples
CLI             = $(BUILD_DIR)/micropost-cli

.PHONY: all configure build test check clean distclean rebuild help \
        cli emacs module examples sample geom2d geom2d-test \
        mcf2graph mcf2graph-test makecirc makecirc-test mpchess mpchess-test \
        gaussian gaussian-test byrne byrne-test automata automata-test \
        figures all-figures dist install package-test

all: build

# Re-run CMake when the cache is missing or the top-level list changed.
$(BUILD_DIR)/CMakeCache.txt: CMakeLists.txt
	$(CMAKE_CONFIGURE)

# Force a configure pass even when the cache is already up to date.
configure:
	$(CMAKE_CONFIGURE)

build: $(BUILD_DIR)/CMakeCache.txt
	$(CMAKE_BUILD)

test check: build
	ctest --test-dir $(BUILD_DIR) --output-on-failure

cli: $(BUILD_DIR)/CMakeCache.txt
	$(CMAKE) --build $(BUILD_DIR) --target micropost-cli -j $(JOBS)

emacs module: $(BUILD_DIR)/CMakeCache.txt
	$(CMAKE) --build $(BUILD_DIR) --target micropost-emacs-module -j $(JOBS)
	@echo "Built $(BUILD_DIR)/micropost-module.so"
	@echo "Use: MICROPOST_MODULE=$(CURDIR)/$(BUILD_DIR)/micropost-module.so emacs ..."

sample: cli
	$(CLI) sample --output $(BUILD_DIR)/sample.svg

examples: cli
	@mkdir -p $(EXAMPLES_DIR)
	$(CLI) tex examples/formula.tex $(EXAMPLES_DIR)/formula.svg
	$(CLI) tex examples/diagram.tex $(EXAMPLES_DIR)/diagram.svg
	$(CLI) mp examples/metapost_only.mp $(EXAMPLES_DIR)/metapost_only.svg
	$(CLI) mp --format ps examples/metapost_only.mp $(EXAMPLES_DIR)/metapost_only.ps
	$(CLI) figure examples/venn.mp $(EXAMPLES_DIR)/venn.svg
	$(CLI) figure --format ps examples/venn.mp $(EXAMPLES_DIR)/venn.ps
	@echo "Examples written to $(EXAMPLES_DIR)/"

# All curated mp-geom2d examples -> build/examples/mp-geom2d/
geom2d: cli
	@mkdir -p $(EXAMPLES_DIR)/mp-geom2d
	@./tests/run_geom2d_tests.sh $(CLI) examples/mp-geom2d $(EXAMPLES_DIR)/mp-geom2d
	@echo "mp-geom2d examples written to $(EXAMPLES_DIR)/mp-geom2d/"

geom2d-test: build
	@./tests/run_geom2d_tests.sh $(CLI) examples/mp-geom2d

# All curated mcf2graph examples -> build/examples/mcf2graph/
mcf2graph: cli
	@mkdir -p $(EXAMPLES_DIR)/mcf2graph
	@./tests/run_mcf2graph_tests.sh $(CLI) examples/mcf2graph $(EXAMPLES_DIR)/mcf2graph
	@echo "mcf2graph examples written to $(EXAMPLES_DIR)/mcf2graph/"

mcf2graph-test: build
	@./tests/run_mcf2graph_tests.sh $(CLI) examples/mcf2graph

# All curated makecirc examples -> build/examples/makecirc/
makecirc: cli
	@mkdir -p $(EXAMPLES_DIR)/makecirc
	@./tests/run_makecirc_tests.sh $(CLI) examples/makecirc $(EXAMPLES_DIR)/makecirc
	@echo "makecirc examples written to $(EXAMPLES_DIR)/makecirc/"

makecirc-test: build
	@./tests/run_makecirc_tests.sh $(CLI) examples/makecirc

# All curated mpchess examples -> build/examples/mpchess/
mpchess: cli
	@mkdir -p $(EXAMPLES_DIR)/mpchess
	@./tests/run_mpchess_tests.sh $(CLI) examples/mpchess $(EXAMPLES_DIR)/mpchess
	@echo "mpchess examples written to $(EXAMPLES_DIR)/mpchess/"

mpchess-test: build
	@./tests/run_mpchess_tests.sh $(CLI) examples/mpchess

# Gaussian data figures (scatter, histograms, joint, PCA circles and
# tiled heatmaps) -> build/examples/gaussian/
gaussian: cli
	@mkdir -p $(EXAMPLES_DIR)/gaussian
	@./tests/run_gaussian_tests.sh $(CLI) examples/gaussian $(EXAMPLES_DIR)/gaussian
	@echo "Gaussian figures written to $(EXAMPLES_DIR)/gaussian/"

gaussian-test: build
	@./tests/run_gaussian_tests.sh $(CLI) examples/gaussian

# byrne.mp figures and inline figure lines -> build/examples/byrne/
byrne: cli
	@mkdir -p $(EXAMPLES_DIR)/byrne
	@./tests/run_byrne_tests.sh $(CLI) examples/byrne $(EXAMPLES_DIR)/byrne
	@echo "byrne examples written to $(EXAMPLES_DIR)/byrne/"

byrne-test: build
	@./tests/run_byrne_tests.sh $(CLI) examples/byrne

# automata.mp examples -> build/examples/automata/
automata: cli
	@mkdir -p $(EXAMPLES_DIR)/automata
	@./tests/run_automata_tests.sh $(CLI) examples/automata $(EXAMPLES_DIR)/automata
	@echo "automata examples written to $(EXAMPLES_DIR)/automata/"

automata-test: build
	@./tests/run_automata_tests.sh $(CLI) examples/automata

# Generate every figure from every example set in one go.
figures: examples geom2d mcf2graph makecirc mpchess gaussian byrne automata
	@echo "All figures written under $(EXAMPLES_DIR)/"

all-figures: figures

# Build a package-install-file tarball.  Its top directory holds
# micropost.el, the package descriptor, the module source, the CMake
# project, and a Makefile that builds the module on first use.
dist:
	rm -rf $(PKGNAME) $(PKG_TAR)
	mkdir -p $(PKGNAME)/emacs $(PKGNAME)/tools
	cp CMakeLists.txt LICENSE THIRD_PARTY_NOTICES README.md $(PKGNAME)/
	cp packaging/Makefile $(PKGNAME)/Makefile
	cp emacs/micropost.el $(PKGNAME)/micropost.el
	sed 's/^(define-package "micropost" "[^"]*"/(define-package "micropost" "$(VERSION)"/' \
	    emacs/micropost-pkg.el > $(PKGNAME)/micropost-pkg.el
	cp emacs/micropost-module.c $(PKGNAME)/emacs/
	cp tools/embed_resources.cpp $(PKGNAME)/tools/
	cp -R include src resources third_party $(PKGNAME)/
	tar -cf $(PKG_TAR) $(PKGNAME)
	rm -rf $(PKGNAME)
	@echo "Wrote $(PKG_TAR)"

# Install the Lisp file and built module into a site-lisp directory.
install: emacs
	install -d $(LISPDIR)
	install -m 644 emacs/micropost.el $(LISPDIR)/micropost.el
	install -m 755 $(BUILD_DIR)/micropost-module$(MODULE_SUFFIX) $(LISPDIR)/

# Exercise the package tarball in a clean Emacs (takes a clean module build).
package-test: dist
	@./tests/test_package.sh $(PKG_TAR)

clean:
	rm -rf $(BUILD_DIR)

distclean: clean

rebuild: clean build

help:
	@echo "MicroPost make targets:"
	@echo "  make / make build   configure if needed and build"
	@echo "  make test           build and run ctest"
	@echo "  make cli            build just micropost-cli"
	@echo "  make emacs          build the Emacs dynamic module"
	@echo "  make dist           build package-install-file tarball $(PKG_TAR)"
	@echo "  make install        install site-lisp files under $(PREFIX)"
	@echo "  make package-test   install tarball in clean Emacs and test it"
	@echo "  make examples       render example figures to $(EXAMPLES_DIR)/"
	@echo "  make geom2d         render all mp-geom2d examples to $(EXAMPLES_DIR)/mp-geom2d/"
	@echo "  make geom2d-test    run all mp-geom2d examples as a test"
	@echo "  make mcf2graph      render all mcf2graph examples to $(EXAMPLES_DIR)/mcf2graph/"
	@echo "  make mcf2graph-test run all mcf2graph examples as a test"
	@echo "  make makecirc       render all makecirc examples to $(EXAMPLES_DIR)/makecirc/"
	@echo "  make makecirc-test  run all makecirc examples as a test"
	@echo "  make mpchess        render all mpchess examples to $(EXAMPLES_DIR)/mpchess/"
	@echo "  make mpchess-test   run all mpchess examples as a test"
	@echo "  make gaussian       render scatter/histogram/PCA figures to $(EXAMPLES_DIR)/gaussian/"
	@echo "  make gaussian-test  run the Gaussian figures as a test"
	@echo "  make byrne          render byrne.mp figures and inline lines to $(EXAMPLES_DIR)/byrne/"
	@echo "  make byrne-test     run the byrne figures/inline lines as a test"
	@echo "  make automata       render automata.mp examples to $(EXAMPLES_DIR)/automata/"
	@echo "  make automata-test  run the automata examples as a test"
	@echo "  make figures        render ALL example figures into $(EXAMPLES_DIR)/"
	@echo "  make sample         render the demo figure to $(BUILD_DIR)/sample.svg"
	@echo "  make configure      re-run CMake configuration"
	@echo "  make clean          remove $(BUILD_DIR)/"
	@echo "  make rebuild        clean, then build"
	@echo ""
	@echo "Variables: BUILD_DIR=$(BUILD_DIR) BUILD_TYPE=$(BUILD_TYPE) JOBS=$(JOBS)"
	@echo "           CMAKE=$(CMAKE) CMAKE_FLAGS='$(CMAKE_FLAGS)'"
