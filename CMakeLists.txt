cmake_minimum_required(VERSION 3.16)
project(micropost VERSION 0.1.0 LANGUAGES C CXX)

set(CMAKE_CXX_STANDARD 17)
set(CMAKE_CXX_STANDARD_REQUIRED ON)
set(CMAKE_CXX_EXTENSIONS OFF)
set(CMAKE_POSITION_INDEPENDENT_CODE ON)

if(NOT CMAKE_BUILD_TYPE)
  set(CMAKE_BUILD_TYPE Release CACHE STRING "" FORCE)
endif()

option(MICROPOST_BUILD_CLI "Build the micropost CLI" ON)
option(MICROPOST_BUILD_TESTS "Build and register tests" ON)
set(MICROPOST_RESOURCE_DIR "${CMAKE_CURRENT_SOURCE_DIR}/resources" CACHE PATH
    "Directory holding tex/, fonts/ and metapost/")
set(MICROPOST_MICROTEX_DIR "${CMAKE_CURRENT_SOURCE_DIR}/third_party/MicroTeX" CACHE PATH
    "MicroTeX source tree")

find_package(PkgConfig REQUIRED)
pkg_check_modules(FREETYPE2 REQUIRED freetype2)
find_package(ZLIB REQUIRED)
find_package(PNG REQUIRED)

# ---- MicroTeX (static, built from the vendored fork) ----------------------
set(BUILD_STATIC ON CACHE BOOL "" FORCE)
set(HAVE_LOG OFF CACHE BOOL "" FORCE)
set(HAVE_CWRAPPER OFF CACHE BOOL "" FORCE)
set(BUILD_EXAMPLE_SVG OFF CACHE BOOL "" FORCE)
set(BUILD_EXAMPLE_MEMCHECK OFF CACHE BOOL "" FORCE)
set(BUILD_EXAMPLE_WIN32 OFF CACHE BOOL "" FORCE)
set(CAIRO OFF CACHE BOOL "" FORCE)
set(QT OFF CACHE BOOL "" FORCE)
set(SKIA OFF CACHE BOOL "" FORCE)
set(GDI OFF CACHE BOOL "" FORCE)
set(MICROTEX_TESTS OFF CACHE BOOL "" FORCE)
set(MICROTEX_FUZZ OFF CACHE BOOL "" FORCE)
add_subdirectory(${MICROPOST_MICROTEX_DIR} ${CMAKE_BINARY_DIR}/microtex-build EXCLUDE_FROM_ALL)

# ---- mplib: the MetaPost engine, from the generated C of MetaPost 3.0 -----
set(MPLIB_SOURCES
  third_party/mplib/mp.c
  third_party/mplib/mpmath.c
  third_party/mplib/mpmathdouble.c
  third_party/mplib/mpmathdecimal.c
  third_party/mplib/mpstrings.c
  third_party/mplib/tfmin.c
  third_party/mplib/psout.c
  third_party/mplib/svgout.c
  third_party/mplib/avl.c
  third_party/mplib/decNumber.c
  third_party/mplib/decContext.c
  third_party/mplib/stubs.c
)
add_library(mplib STATIC ${MPLIB_SOURCES})
target_include_directories(mplib PUBLIC ${CMAKE_CURRENT_SOURCE_DIR}/third_party/mplib)
# The WEB-generated C uses assert() for side effects, so NDEBUG must stay off.
target_compile_options(mplib PRIVATE -w -fno-strict-aliasing -UNDEBUG)
target_link_libraries(mplib PUBLIC ZLIB::ZLIB PNG::PNG m)

# ---- embedded resources ----------------------------------------------------
# The static library carries its LaTeX files, fonts and plain.mp, so an
# executable (or Emacs module) only needs libmicropost and the header.
# A small C++ build-time tool generates the embedded C++ source; no Python
# interpreter is required.
file(GLOB_RECURSE MICROPOST_RES_FILES CONFIGURE_DEPENDS ${MICROPOST_RESOURCE_DIR}/*)
list(SORT MICROPOST_RES_FILES)
set(MICROPOST_EMBED_TOOL micropost-embed-resources)
add_executable(${MICROPOST_EMBED_TOOL} tools/embed_resources.cpp)
set_target_properties(${MICROPOST_EMBED_TOOL} PROPERTIES
  RUNTIME_OUTPUT_DIRECTORY ${CMAKE_BINARY_DIR})
set(MICROPOST_EMBED_CPP ${CMAKE_BINARY_DIR}/embedded_resources.cpp)
add_custom_command(
  OUTPUT ${MICROPOST_EMBED_CPP}
  COMMAND ${MICROPOST_EMBED_TOOL} ${MICROPOST_RESOURCE_DIR} ${MICROPOST_EMBED_CPP}
  DEPENDS ${MICROPOST_EMBED_TOOL} ${MICROPOST_RES_FILES}
  COMMENT "Embedding MicroPost resources"
  VERBATIM
)

# ---- MicroPost -------------------------------------------------------------
add_library(micropost STATIC
  src/micropost.cpp
  src/tex_engine.cpp
  src/mplib_engine.cpp
  src/shapes.cpp
  ${MICROPOST_EMBED_CPP}
)
target_include_directories(micropost PUBLIC
  ${CMAKE_CURRENT_SOURCE_DIR}/include
  PRIVATE ${CMAKE_CURRENT_SOURCE_DIR}/src
)
target_include_directories(micropost PRIVATE ${FREETYPE2_INCLUDE_DIRS})
target_compile_options(micropost PRIVATE -Wall -Wextra)
target_compile_definitions(micropost PRIVATE
  MICROPOST_RESOURCE_DIR="${MICROPOST_RESOURCE_DIR}"
)
target_link_libraries(micropost PUBLIC
  microtex
  mplib
  ${FREETYPE2_LIBRARIES}
  PNG::PNG
  ZLIB::ZLIB
  m
)

if(MICROPOST_BUILD_CLI)
  add_executable(micropost-cli tools/micropost-cli.cpp)
  target_link_libraries(micropost-cli PRIVATE micropost)
endif()

# Optional: a starter Emacs dynamic module (needs emacs-module.h).
find_path(EMACS_MODULE_INCLUDE_DIR emacs-module.h)
if(EMACS_MODULE_INCLUDE_DIR)
  add_library(micropost-emacs-module MODULE emacs/micropost-module.c)
  target_include_directories(micropost-emacs-module PRIVATE ${EMACS_MODULE_INCLUDE_DIR})
  set_target_properties(micropost-emacs-module PROPERTIES
    PREFIX "" OUTPUT_NAME "micropost-module" LINKER_LANGUAGE CXX)
  if(DEFINED EMACS_MODULE_SUFFIX AND NOT EMACS_MODULE_SUFFIX STREQUAL "")
    set_target_properties(micropost-emacs-module PROPERTIES
      SUFFIX "${EMACS_MODULE_SUFFIX}")
  endif()
  target_link_libraries(micropost-emacs-module PRIVATE micropost)
endif()

if(MICROPOST_BUILD_TESTS)
  enable_testing()
  add_executable(micropost-c-api-test tests/test_c_api.c)
  set_target_properties(micropost-c-api-test PROPERTIES LINKER_LANGUAGE CXX)
  target_link_libraries(micropost-c-api-test PRIVATE micropost)
  add_test(NAME micropost_c_api
    COMMAND ${CMAKE_COMMAND} -E env MICROPOST_RES=${MICROPOST_RESOURCE_DIR}
            $<TARGET_FILE:micropost-c-api-test>)
  add_test(NAME micropost_smoke
    COMMAND ${CMAKE_COMMAND} -E env MICROPOST_RES=${MICROPOST_RESOURCE_DIR}
            ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_tests.sh $<TARGET_FILE:micropost-cli>)
  add_test(NAME micropost_geom2d
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_geom2d_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/mp-geom2d
            ${CMAKE_BINARY_DIR}/test-output/mp-geom2d-ctest)
  set_tests_properties(micropost_geom2d PROPERTIES TIMEOUT 600)
  add_test(NAME micropost_mcf2graph
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_mcf2graph_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/mcf2graph
            ${CMAKE_BINARY_DIR}/test-output/mcf2graph-ctest)
  set_tests_properties(micropost_mcf2graph PROPERTIES TIMEOUT 600)
  add_test(NAME micropost_makecirc
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_makecirc_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/makecirc
            ${CMAKE_BINARY_DIR}/test-output/makecirc-ctest)
  set_tests_properties(micropost_makecirc PROPERTIES TIMEOUT 600)
  add_test(NAME micropost_mpchess
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_mpchess_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/mpchess
            ${CMAKE_BINARY_DIR}/test-output/mpchess-ctest)
  set_tests_properties(micropost_mpchess PROPERTIES TIMEOUT 600)
  add_test(NAME micropost_gaussian
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_gaussian_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/gaussian
            ${CMAKE_BINARY_DIR}/test-output/gaussian-ctest)
  set_tests_properties(micropost_gaussian PROPERTIES TIMEOUT 300)
  add_test(NAME micropost_byrne
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_byrne_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/byrne
            ${CMAKE_BINARY_DIR}/test-output/byrne-ctest)
  set_tests_properties(micropost_byrne PROPERTIES TIMEOUT 300)
  add_test(NAME micropost_automata
    COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/run_automata_tests.sh
            $<TARGET_FILE:micropost-cli>
            ${CMAKE_CURRENT_SOURCE_DIR}/examples/automata
            ${CMAKE_BINARY_DIR}/test-output/automata-ctest)
  set_tests_properties(micropost_automata PROPERTIES TIMEOUT 300)
  if(TARGET micropost-emacs-module)
    find_program(EMACS_EXECUTABLE emacs)
    if(EMACS_EXECUTABLE)
      add_test(NAME micropost_emacs
        COMMAND ${CMAKE_CURRENT_SOURCE_DIR}/tests/test_emacs.sh
                ${EMACS_EXECUTABLE} ${CMAKE_CURRENT_SOURCE_DIR}
                $<TARGET_FILE:micropost-emacs-module>)
    endif()
  endif()
endif()
