/* micropost-module.c -- a minimal Emacs dynamic module over libmicropost.
 *
 * This file is deliberately small: it maps the three MicroPost entry points
 * to Lisp functions and turns libmicropost errors into Emacs signals.  The
 * Lisp package on top (micropost.el) is where previews, buffers and Org
 * helpers belong.
 */
#include <emacs-module.h>

#include <stdlib.h>
#include <string.h>

#include "micropost.h"

int plugin_is_GPL_compatible;

static int g_inited = 0;

static void signal_error(emacs_env* env, const char* message) {
  emacs_value sym = env->intern(env, "error");
  emacs_value msg = env->make_string(env, message, (ptrdiff_t)strlen(message));
  emacs_value data = env->funcall(env, env->intern(env, "list"), 1, &msg);
  env->non_local_exit_signal(env, sym, data);
}

static int get_string(emacs_env* env, emacs_value value, char** out, ptrdiff_t* out_len) {
  ptrdiff_t size = 0;
  if (!env->copy_string_contents(env, value, NULL, &size)) return 0;
  char* buf = (char*)malloc((size_t)size);
  if (buf == NULL) return 0;
  if (!env->copy_string_contents(env, value, buf, &size)) {
    free(buf);
    return 0;
  }
  *out = buf;
  if (out_len != NULL) *out_len = size > 0 ? size - 1 : 0;
  return 1;
}

static int get_number(emacs_env* env, emacs_value value, double* out) {
  emacs_value type = env->type_of(env, value);
  if (env->eq(env, type, env->intern(env, "integer"))) {
    *out = (double)env->extract_integer(env, value);
    return 1;
  }
  if (env->eq(env, type, env->intern(env, "float"))) {
    *out = env->extract_float(env, value);
    return 1;
  }
  return 0;
}

static emacs_value Fmodule_p(emacs_env* env, ptrdiff_t nargs, emacs_value* args, void* data) {
  (void)nargs; (void)args; (void)data;
  return env->intern(env, "t");
}

static emacs_value Fversion(emacs_env* env, ptrdiff_t nargs, emacs_value* args, void* data) {
  (void)nargs; (void)args; (void)data;
  const char* v = micropost_version();
  return env->make_string(env, v, (ptrdiff_t)strlen(v));
}

static emacs_value Finit(emacs_env* env, ptrdiff_t nargs, emacs_value* args, void* data) {
  (void)data;
  char* res = NULL;
  if (nargs >= 1 && env->is_not_nil(env, args[0])) {
    if (!get_string(env, args[0], &res, NULL)) return env->intern(env, "nil");
  }
  int ok = micropost_init(res);
  free(res);
  if (!ok) {
    signal_error(env, micropost_last_error());
    return env->intern(env, "nil");
  }
  g_inited = 1;
  return env->intern(env, "t");
}

static emacs_value Fshutdown(emacs_env* env, ptrdiff_t nargs, emacs_value* args, void* data) {
  (void)nargs; (void)args; (void)data;
  micropost_shutdown();
  g_inited = 0;
  return env->intern(env, "nil");
}

static emacs_value Frender(emacs_env* env, ptrdiff_t nargs, emacs_value* args, void* data) {
  (void)data;
  emacs_value nil = env->intern(env, "nil");
  if (nargs < 2) {
    signal_error(env, "micropost-render needs INPUT and KIND");
    return nil;
  }
  char* input = NULL;
  char* kind = NULL;
  char* format = NULL;
  char* mode = NULL;
  char* background = NULL;
  emacs_value result = nil;
  micropost_options opts;
  memset(&opts, 0, sizeof(opts));

  if (!get_string(env, args[0], &input, NULL) || !get_string(env, args[1], &kind, NULL)) {
    signal_error(env, "micropost-render: expected string arguments");
    goto done;
  }

  if (nargs >= 3 && env->is_not_nil(env, args[2])) {
    if (!get_string(env, args[2], &format, NULL)) {
      signal_error(env, "FORMAT must be a string");
      goto done;
    }
  }
  micropost_format fmt = MICROPOST_SVG;
  if (format != NULL && (strcmp(format, "ps") == 0 || strcmp(format, "postscript") == 0))
    fmt = MICROPOST_PS;

  if (nargs >= 4 && env->is_not_nil(env, args[3])) {
    double size = 0;
    if (!get_number(env, args[3], &size)) {
      signal_error(env, "SIZE must be a number");
      goto done;
    }
    opts.font_size = (float)size;
  }

  if (nargs >= 5 && env->is_not_nil(env, args[4])) {
    if (!get_string(env, args[4], &mode, NULL)) {
      signal_error(env, "MODE must be a string");
      goto done;
    }
    if (strcmp(mode, "math") == 0) opts.mode = MICROPOST_MATH;
    else if (strcmp(mode, "mixed") == 0) opts.mode = MICROPOST_MIXED;
    else if (strcmp(mode, "document") == 0) opts.mode = MICROPOST_DOCUMENT;
    else {
      signal_error(env, "MODE must be \"math\", \"mixed\" or \"document\"");
      goto done;
    }
  }

  if (nargs >= 6 && env->is_not_nil(env, args[5]))
    opts.display = 1;

  if (nargs >= 7 && env->is_not_nil(env, args[6])) {
    double width = 0;
    if (!get_number(env, args[6], &width)) {
      signal_error(env, "WIDTH must be a number");
      goto done;
    }
    opts.width = (float)width;
  }

  if (nargs >= 8 && env->is_not_nil(env, args[7])) {
    if (!get_string(env, args[7], &background, NULL)) {
      signal_error(env, "BACKGROUND must be a colour string");
      goto done;
    }
    opts.background = background;
  }

  if (!g_inited) {
    if (!micropost_init(NULL)) {
      signal_error(env, micropost_last_error());
      goto done;
    }
    g_inited = 1;
  }

  char* out = NULL;
  size_t len = 0;
  int ok;
  if (strcmp(kind, "tex") == 0) {
    ok = micropost_render_tex(input, fmt, &opts, &out, &len);
  } else if (strcmp(kind, "mp") == 0 || strcmp(kind, "metapost") == 0) {
    ok = micropost_render_metapost(input, fmt, &opts, &out, &len);
  } else if (strcmp(kind, "figure") == 0 || strcmp(kind, "micropost") == 0) {
    ok = micropost_render(input, fmt, &opts, &out, &len);
  } else {
    signal_error(env, "KIND must be \"tex\", \"mp\" or \"figure\"");
    goto done;
  }
  if (!ok) {
    signal_error(env, micropost_last_error());
    goto done;
  }
  result = env->make_string(env, out, (ptrdiff_t)len);
  micropost_free(out);

done:
  free(input);
  free(kind);
  free(format);
  free(mode);
  free(background);
  return result;
}

static void define_function(emacs_env* env, const char* name, ptrdiff_t min_arity,
                            ptrdiff_t max_arity, emacs_value (*fn)(emacs_env*, ptrdiff_t,
                                                                   emacs_value*, void*),
                            const char* doc) {
  emacs_value func = env->make_function(env, min_arity, max_arity, fn, doc, NULL);
  emacs_value args[2] = { env->intern(env, name), func };
  env->funcall(env, env->intern(env, "defalias"), 2, args);
}

int emacs_module_init(struct emacs_runtime* runtime) {
  emacs_env* env = runtime->get_environment(runtime);
  define_function(env, "micropost--module-p", 0, 0, Fmodule_p,
                  "Return non-nil if the MicroPost dynamic module is loaded.");
  define_function(env, "micropost-version", 0, 0, Fversion,
                  "Return the MicroPost library version.");
  define_function(env, "micropost-init", 0, 1, Finit,
                  "Initialize MicroPost, optionally from resource directory RES.");
  define_function(env, "micropost-shutdown", 0, 0, Fshutdown,
                  "Release MicroPost's engines.");
  define_function(env, "micropost-render", 2, 8, Frender,
                  "Render INPUT with MicroPost.\n"
                  "KIND is \"tex\" (MicroTeX), \"mp\" (MetaPost) or \"figure\"\n"
                  "(MetaPost with btex labels typeset by MicroTeX).\n"
                  "FORMAT is \"svg\" (default) or \"ps\"; SIZE overrides the font size.\n"
                  "Optional TeX layout arguments: MODE (\"math\" default, \"mixed\" or\n"
                  "\"document\"), DISPLAY (non-nil selects display style), WIDTH (wrap\n"
                  "width in pixels) and BACKGROUND (colour string such as \"#ffffff\").\n"
                  "The result is a string with the vector graphic.");
  return 0;
}
