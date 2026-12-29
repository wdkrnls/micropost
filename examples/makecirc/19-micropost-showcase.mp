% MicroPost showcase: makecirc circuit with MicroTeX labels and formulas.
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(19);
  source.a(origin, AC, 90, "v", "\modarg{220}{30}");
  resistor.a(S.a.p+(2cm,1cm), normal, 0, "R", "10\kohm");
  centreof.A(R.a.r+(2cm,0), (xpart R.a.r + 2cm, ypart S.a.n - 1cm), cap);
  capacitor.a(c.A, normal, phi.A, "C", "1\,\mu\text{F}");
  wire(S.a.p, R.a.l, udsq);
  wire(R.a.r, C.a.l, rlsq);
  wireU(S.a.n, C.a.r, -1cm, udsq);
  label.bot(textext("RC series circuit: $\tau = RC$, $|H(\omega)| = 1/\sqrt{1+(\omega RC)^2}$")
            scaled 0.75, (2.2cm, -1.3cm));
endfig;
bye
