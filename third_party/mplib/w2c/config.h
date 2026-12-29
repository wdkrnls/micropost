/* Minimal replacement for web2c's w2c/config.h, for embedding mplib without
   kpathsea.  Only the types and a few configuration macros the generated
   mplib C sources actually need are provided. */
#ifndef WEB2C_CONFIG_H
#define WEB2C_CONFIG_H

#include <stdint.h>
#include <stddef.h>
#include <sys/types.h>
#include <stdarg.h>
#include <limits.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <errno.h>
#include <float.h>
#include <assert.h>

#ifndef xstrdup
#define xstrdup strdup
#endif
#ifndef FATAL1
#define FATAL1(str, e1) do { fprintf (stderr, str, e1); exit (EXIT_FAILURE); } while (0)
#endif

#define HAVE_UNISTD_H 1
#define HAVE_SYS_TIME_H 1
#define HAVE_SYS_STAT_H 1
#define HAVE_STDINT_H 1
#define HAVE_STRING_H 1
#define HAVE_STDLIB_H 1

#ifndef SCHAR_TYPE
#define SCHAR_TYPE signed char
#endif
typedef SCHAR_TYPE schar;

#define INTEGER_TYPE int
#define INTEGER_MAX INT_MAX
#define INTEGER_MIN INT_MIN
typedef INTEGER_TYPE integer;

typedef off_t longinteger;
#define LONGINTEGER_TYPE long
#define LONGINTEGER_PRI "l"

#ifndef WIN32
typedef int64_t integer64;
#endif

#if defined(__GNUC__) && __GNUC__ >= 3
#define WEB2C_NORETURN __attribute__((__noreturn__))
#else
#define WEB2C_NORETURN
#endif

#ifdef __cplusplus
extern "C" {
#endif
extern void uexit (int status);
#ifdef __cplusplus
}
#endif

#endif /* WEB2C_CONFIG_H */
