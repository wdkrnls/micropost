#ifndef MICROPOST_H
#define MICROPOST_H

#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

/* MicroPost: MetaPost and MicroTeX in one small library.
 *
 * Three entry points:
 *   micropost_render_metapost  classic MetaPost figures (SVG or PostScript)
 *   micropost_render_tex       MicroTeX typesetting and diagrams (SVG or PostScript)
 *   micropost_render           MetaPost figures whose btex...etex labels are
 *                              typeset by MicroTeX (the MicroPost combination)
 *
 * Every function returns 1 on success and 0 on failure.  Output is allocated
 * with malloc() and must be released with micropost_free().
 */

typedef enum micropost_format {
  MICROPOST_SVG = 0,
  MICROPOST_PS = 1
} micropost_format;

typedef enum micropost_mode {
  MICROPOST_MATH = 0,
  MICROPOST_MIXED = 1,
  MICROPOST_DOCUMENT = 2
} micropost_mode;

typedef struct micropost_options {
  /* TeX: font size in pixels (default 20).  MetaPost: btex label size in
     points (default 10).  0 selects the default. */
  float font_size;
  /* TeX only: wrap width in pixels, 0 = unlimited. */
  float width;
  /* TeX only: one of micropost_mode. */
  int mode;
  /* TeX only: display style. */
  int display;
  /* Optional background colour, e.g. "#ffffff"; NULL for transparent. */
  const char* background;
} micropost_options;

/* Initialize the library.  res_dir is the directory holding tex/, fonts/ and
 * metapost/.  If NULL, the MICROPOST_RES environment variable is consulted,
 * then the resource directory compiled into the library. */
int micropost_init(const char* res_dir);

/* Release the library.  Safe to call when not initialized. */
void micropost_shutdown(void);

/* Version string of the library (static storage). */
const char* micropost_version(void);

/* Human-readable description of the last failure on this thread. */
const char* micropost_last_error(void);

/* Standalone MicroTeX: a formula, label or document body to SVG or PS. */
int micropost_render_tex(const char* tex, micropost_format format,
                         const micropost_options* options,
                         char** out_data, size_t* out_len);

/* Plain MetaPost figure; btex...etex labels are typeset by MicroTeX as well. */
int micropost_render_metapost(const char* source, micropost_format format,
                              const micropost_options* options,
                              char** out_data, size_t* out_len);

/* The MicroPost feature: MetaPost geometry plus MicroTeX typesetting. */
int micropost_render(const char* source, micropost_format format,
                     const micropost_options* options,
                     char** out_data, size_t* out_len);

/* One inline MetaPost figure for micropost_render_line.  `name` is what the
 * line refers to with \mpfig{name}; `metapost` is the MetaPost code drawing
 * the excerpt.  `scale` multiplies the natural size (0 or 1 = natural). */
typedef struct micropost_inline_figure {
  const char* name;
  const char* metapost;
  float scale;
} micropost_inline_figure;

/* Render one mixed prose/math line with inline MetaPost figures spliced in.
 *
 * `tex` uses MicroTeX mixed mode (prose with $...$ / \(...\) and \mpfig{name}
 * references).  `setup_metapost` is executed before each inline snippet and
 * normally defines the main figure state (e.g. `input byrne;` + points/lines
 * and synonyms).  Each snippet is drawn in that state and embedded at the
 * position of its \mpfig{name} reference, vertically centred on the math axis.
 * SVG output only for now. */
int micropost_render_line(const char* tex,
                          const char* setup_metapost,
                          const micropost_inline_figure* figures,
                          size_t figure_count,
                          micropost_format format,
                          const micropost_options* options,
                          char** out_data, size_t* out_len);

/* Free data returned by the render functions. */
void micropost_free(void* data);

#ifdef __cplusplus
}
#endif

#endif /* MICROPOST_H */
