/* A pure C consumer of the MicroPost API, the way an Emacs module would use it. */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include "micropost.h"

static int failures = 0;

static void expect(int condition, const char* what) {
  if (!condition) {
    fprintf(stderr, "FAIL: %s: %s\n", what, micropost_last_error());
    failures++;
  }
}

static int render_and_check(const char* what, int (*fn)(const char*, micropost_format,
                                                         const micropost_options*, char**, size_t*),
                            const char* input) {
  char* data = NULL;
  size_t len = 0;
  if (!fn(input, MICROPOST_SVG, NULL, &data, &len)) {
    fprintf(stderr, "FAIL: %s: %s\n", what, micropost_last_error());
    failures++;
    return 0;
  }
  expect(data != NULL && len > 100, what);
  expect(data != NULL && strstr(data, "<svg") != NULL, what);
  micropost_free(data);
  return 1;
}

int main(void) {
  expect(strcmp(micropost_version(), "0.1.0") == 0, "version");

  if (!micropost_init(NULL)) {
    fprintf(stderr, "FAIL: init: %s\n", micropost_last_error());
    return 1;
  }

  render_and_check("tex formula", micropost_render_tex, "\\sum_{k=1}^n k = \\frac{n(n+1)}{2}");
  render_and_check("metapost only", micropost_render_metapost,
                   "beginfig(1); draw fullcircle scaled 2cm; endfig; end;");
  render_and_check("micropost figure", micropost_render,
                   "beginfig(1); draw (0,0)--(2cm,0); "
                   "label.top(btex $x^2$ etex, (1cm,0)); endfig; end;");

  /* Inline MetaPost figure spliced into one mixed prose/math line. */
  {
    micropost_inline_figure fig;
    fig.name = "seg";
    fig.metapost = "draw (0,0)--(1cm,0) withpen pencircle scaled 2bp withcolor red;";
    fig.scale = 0.4f;
    char* line = NULL;
    size_t line_len = 0;
    expect(micropost_render_line("See $\\mpfig{seg}$ here.", "", &fig, 1,
                                 MICROPOST_SVG, NULL, &line, &line_len),
           "inline figure line renders");
    expect(line != NULL && strstr(line, "<svg x=\"0\" y=\"0\"") != NULL,
           "inline figure embedded in line SVG");
    micropost_free(line);
  }

  /* A reused engine after shutdown: an Emacs module may be unloaded/reloaded. */
  micropost_shutdown();
  if (!micropost_init(NULL)) {
    fprintf(stderr, "FAIL: re-init: %s\n", micropost_last_error());
    return 1;
  }
  render_and_check("tex after re-init", micropost_render_tex, "a^2+b^2=c^2");
  render_and_check("figure after re-init", micropost_render,
                   "beginfig(1); fill fullcircle scaled 1cm withcolor red; endfig; end;");

  /* Errors must be reported, not crash. */
  char* data = NULL;
  size_t len = 0;
  expect(!micropost_render("beginfig(1); draw (0,0)--(1,", MICROPOST_SVG, NULL, &data, &len),
         "broken MetaPost rejected");
  expect(micropost_last_error()[0] != '\0', "error message available");

  micropost_shutdown();
  if (failures == 0) printf("C API test passed\n");
  return failures == 0 ? 0 : 1;
}
