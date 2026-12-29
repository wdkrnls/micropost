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
  emacs_value data = env->make_string(env, message, (ptrdiff_t)strlen(message));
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
  if (nargs < 2) {
    signal_error(env, "micropost-render needs INPUT and KIND");
    return env->intern(env, "nil");
  }
  char* input = NULL;
  char* kind = NULL;
  char* format = NULL;
  if (!get_string(env, args[0], &input, NULL) || !get_string(env, args[1], &kind, NULL)) {
    free(input); free(kind);
    return env->intern(env, "nil");
  }
  if (nargs >= 3 && env->is_not_nil(env, args[2])) {
    if (!get_string(env, args[2], &format, NULL)) {
      free(input); free(kind);
      return env->intern(env, "nil");
    }
  }
  micropost_format fmt = MICROPOST_SVG;
  if (format != NULL && (strcmp(format, "ps") == 0 || strcmp(format, "postscript") == 0))
    fmt = MICROPOST_PS;
  free(format);

  micropost_options opts;
  memset(&opts, 0, sizeof(opts));
  if (nargs >= 4 && env->is_not_nil(env, args[3])) {
    emacs_value type = env->type_of(env, args[3]);
    if (env->eq(env, type, env->intern(env, "integer"))) {
      opts.font_size = (float)env->extract_integer(env, args[3]);
    } else if (env->eq(env, type, env->intern(env, "float"))) {
      opts.font_size = (float)env->extract_float(env, args[3]);
    } else {
      free(input); free(kind);
      signal_error(env, "SIZE must be a number");
      return env->intern(env, "nil");
    }
  }

  if (!g_inited) {
    if (!micropost_init(NULL)) {
      signal_error(env, micropost_last_error());
      free(input); free(kind);
      return env->intern(env, "nil");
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
    free(input); free(kind);
    signal_error(env, "KIND must be \"tex\", \"mp\" or \"figure\"");
    return env->intern(env, "nil");
  }
  free(input);
  free(kind);
  if (!ok) {
    signal_error(env, micropost_last_error());
    return env->intern(env, "nil");
  }
  emacs_value result = env->make_string(env, out, (ptrdiff_t)len);
  micropost_free(out);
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
  define_function(env, "micropost-version", 0, 0, Fversion,
                  "Return the MicroPost library version.");
  define_function(env, "micropost-init", 0, 1, Finit,
                  "Initialize MicroPost, optionally from resource directory RES.");
  define_function(env, "micropost-shutdown", 0, 0, Fshutdown,
                  "Release MicroPost's engines.");
  define_function(env, "micropost-render", 2, 4, Frender,
                  "Render INPUT with MicroPost.\n"
                  "KIND is \"tex\" (MicroTeX), \"mp\" (MetaPost) or \"figure\"\n"
                  "(MetaPost with btex labels typeset by MicroTeX).\n"
                  "FORMAT is \"svg\" (default) or \"ps\"; SIZE overrides the font size.\n"
                  "The result is a string with the vector graphic.");
  return 0;
}
