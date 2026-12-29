/* Stubs for the parts of mplib's optional support code that MicroPost does
   not build: the PNG backend and the GMP/MPFR/MPFI number systems.  MetaPost
   is used with its classic scaled number system and only ships out vector
   formats through MicroPost's own exporters. */
#include "mpconfig.h"
#include <w2c/config.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <math.h>
#include "mplib.h"
#include "mpmathdouble.h"

/* PNG backend (pngout.c is not built). */
void mp_png_backend_initialize (MP mp) { (void) mp; }
void mp_png_backend_free (MP mp) { (void) mp; }
int mp_png_gr_ship_out (void *hh, const char *options, int standalone) {
  (void) hh; (void) options; (void) standalone; return 0;
}
int mp_png_ship_out (void *hh, const char *options) {
  (void) hh; (void) options; return 0;
}

/* High precision number systems fall back to double precision if selected. */
void *mp_initialize_binary_math (MP mp) { return mp_initialize_double_math (mp); }
void *mp_initialize_interval_math (MP mp) { return mp_initialize_double_math (mp); }

/* Version strings referenced by mp_show_library_versions(). */
const char *COMPILED_CAIRO_VERSION_STRING = "";
const char *cairo_version_string (void) { return ""; }
const char *COMPILED_MPFR_VERSION_STRING = "";
const char *mpfr_get_version (void) { return ""; }
const char *COMPILED_MPFI_VERSION_STRING = "";
const char *mpfi_get_version (void) { return ""; }
int COMPILED__GNU_MP_VERSION = 0;
int COMPILED__GNU_MP_VERSION_MINOR = 0;
int COMPILED__GNU_MP_VERSION_PATCHLEVEL = 0;
const char * const COMPILED_gmp_version = "";
const char *COMPILED_PIXMAN_VERSION_STRING = "";
const char *pixman_version_string (void) { return ""; }
