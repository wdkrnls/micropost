# MicroPost -- a small Make front end over the CMake build.
#
#   make              configure (if needed) and build everything
#   make test         build and run the test suite
#   make examples     render the example figures into build/examples/
#   make sample       render the built-in demo figure to build/sample.svg
#   make emacs        build the Emacs dynamic module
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

CMAKE_CONFIGURE = $(CMAKE) -S $(CURDIR) -B $(BUILD_DIR) \
                  -DCMAKE_BUILD_TYPE=$(BUILD_TYPE) $(CMAKE_FLAGS)
CMAKE_BUILD     = $(CMAKE) --build $(BUILD_DIR) -j $(JOBS)
EXAMPLES_DIR    = $(BUILD_DIR)/examples
CLI             = $(BUILD_DIR)/micropost-cli

.PHONY: all configure build test check clean distclean rebuild help \
        cli emacs module examples sample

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
	@echo "  make examples       render example figures to $(EXAMPLES_DIR)/"
	@echo "  make sample         render the demo figure to $(BUILD_DIR)/sample.svg"
	@echo "  make configure      re-run CMake configuration"
	@echo "  make clean          remove $(BUILD_DIR)/"
	@echo "  make rebuild        clean, then build"
	@echo ""
	@echo "Variables: BUILD_DIR=$(BUILD_DIR) BUILD_TYPE=$(BUILD_TYPE) JOBS=$(JOBS)"
	@echo "           CMAKE=$(CMAKE) CMAKE_FLAGS='$(CMAKE_FLAGS)'"
