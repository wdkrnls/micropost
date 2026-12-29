if known mpgdd_tra_loaded: endinput fi;
numeric mpgdd_tra_loaded; mpgdd_tra_loaded := 1;
%% === Pseudo-transparence =====================================================
%% Code emprunté à Anthony Phan :
%%   http://www-math.univ-poitiers.fr/~phan/metalpha.html

color   gdd_tc;
numeric gdd_ta;
picture gdd_ap;

def gdd_AlphaFill expr c =
    gdd_ap := nullpicture;
    gdd_AlphaPicture(currentpicture,c);
    addto currentpicture also gdd_ap;
enddef;

vardef gdd_AlphaPicture(expr p,c) =
    save p_; picture p_;
    p_ := nullpicture;
    addto p_ contour c withcolor gdd_ta[background,gdd_tc];
    for p__ within p:
      if (not clipped p__) and (not bounded p__):
        addto p_ also p__ withcolor
         gdd_ta[(redpart p__,greenpart p__,bluepart p__), gdd_tc];
      else:
        begingroup save gdd_ap;
         picture gdd_ap; gdd_ap = nullpicture;
         gdd_AlphaPicture(p__,pathpart p__);
         addto p_ also gdd_ap;
        endgroup;
      fi
    endfor;
    clip p_ to c;
    addto gdd_ap also p_;
enddef;

vardef colorieAvecTransparence(expr p,c,a)  =
    if known mpcompat_version: % MicroPost: real alpha in vector output
      if path p:
        fill (p gddEnPlace) withcolor c
          withprescript "MICROPOST-ALPHA:" & decimal a
      else:
        fill ((gddTraceObjet p) gddEnPlace) withcolor c
          withprescript "MICROPOST-ALPHA:" & decimal a
      fi
    elseif known mplib: % if we are using luamplib
      if path p:
        fill (p gddEnPlace) withcolor c withtransparency(1,a)
      else:
        fill ((gddTraceObjet p) gddEnPlace) withcolor c withtransparency(1,a)
      fi
    else: % classical metapost
      gdd_tc := c; gdd_ta := a;
      if path p:
        gdd_AlphaFill (p gddEnPlace)
      else:
        gdd_AlphaFill ((gddTraceObjet p) gddEnPlace)
      fi
    fi
enddef;

vardef gddAlphaFill(expr p,c,a) = colorieAvecTransparence(p,c,a) enddef;

% Some examples spell the helper with a capital letter.  A statement wrapper
% works where `let` would lose vardef's statement-call behaviour.
def ColorieAvecTransparence(expr p,c,a) = colorieAvecTransparence(p,c,a) enddef;

endinput;
