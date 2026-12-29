% MicroPost compatibility prelude.
% Loaded automatically before every MetaPost figure run by MicroPost.
% It provides the string-label macros that MetaPost packages written for
% latexmp/luamplib expect, backed by MicroTeX rather than an external TeX.

if known mpcompat_version: endinput fi;
numeric mpcompat_version;
mpcompat_version := 1;

% Typeset a prose/math label given as a MetaPost string expression.  The
% marker tells MicroPost's make_text bridge to use MicroTeX's mixed
% prose+math mode ("text with $...$ or \(...\) in it").
vardef textext(expr s) =
  maketext("%%micropost-mixed%%" & s)
enddef;

vardef TEX(expr s) =
  maketext("%%micropost-mixed%%" & s)
enddef;

% Plain MetaPost string labels such as label("hello", z) normally ask for a
% TFM font through `infont`.  MicroPost has no TFM fonts; route string labels
% through the same MicroTeX `textext()` path, keeping plain's alignment rules.
vardef thelabel@#(expr s,z) =
  save p; picture p;
  if picture s: p = s
  else: p = textext(s) scaled defaultscale
  fi;
  p shifted (z + labeloffset*laboff@# -
     (labxf@#*lrcorner p + labyf@#*ulcorner p
       + (1-labxf@#-labyf@#)*llcorner p))
enddef;

% latexmp's user preamble variable, accepted (and ignored) for compatibility:
% MicroTeX needs no preamble and its packages are compiled into MicroPost.
string lblPreambule;
lblPreambule := "";

endinput
