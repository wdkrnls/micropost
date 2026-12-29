% latex.mp -- MicroPost compatibility shim for the classic latex.mp API
% (JL Diaz), used by makecirc.mp and similar packages.
%
% Classic latex.mp writes btex...etex requests to <jobname>.mpt and needs a
% second MetaPost run driven by LaTeX.  MicroPost typesets string labels
% directly with MicroTeX through textext() (mixed prose+math mode), so no
% auxiliary file, no second run and no external LaTeX are needed.
%
% API kept: LaTeXsetup, NumPic, LaTeXPic[], initlatex(s), latex(s).

if known mp_latexmp_loaded: endinput fi;
numeric mp_latexmp_loaded;
mp_latexmp_loaded := 1;

string LaTeXsetup;
LaTeXsetup := "";
numeric NumPic;
NumPic := 0;
picture LaTeXPic[];   % kept for API compatibility; not used by textext()

% initlatex() only supplied a LaTeX preamble in the original package.
% MicroTeX's packages are built in, so the argument is accepted and ignored.
def initlatex primary s = enddef;

vardef latex@#(expr txt) =
  NumPic := NumPic + 1;
  if string txt:
    textext(txt)
  else:
    % Keep the old behaviour for a picture argument passed to latex():
    % return it aligned at the origin.
    thelabel@#(txt, origin)
  fi
enddef;

endinput
