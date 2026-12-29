/*2:*/
#line 40 "../../../source/texk/web2c/mplibdir/mpmath.w"

#ifndef MPMATH_H
#define MPMATH_H 1
#include "mpmp.h" 
/*4:*/
#line 119 "../../../source/texk/web2c/mplibdir/mpmath.w"

void*mp_initialize_scaled_math(MP mp);
void mp_set_number_from_double(mp_number*A,double B);
void mp_pyth_add(MP mp,mp_number*r,mp_number a,mp_number b);
double mp_number_to_double(mp_number A);

/*:4*//*16:*/
#line 692 "../../../source/texk/web2c/mplibdir/mpmath.w"


mpinteger64 mp_take_fraction(MP mp,mpinteger64 q,integer64 f);

/*:16*//*20:*/
#line 781 "../../../source/texk/web2c/mplibdir/mpmath.w"


integer64 mp_make_scaled(MP mp,mpinteger64 p,mpinteger64 q);

/*:20*/
#line 44 "../../../source/texk/web2c/mplibdir/mpmath.w"

#endif
#line 46 "../../../source/texk/web2c/mplibdir/mpmath.w"

/*:2*/
