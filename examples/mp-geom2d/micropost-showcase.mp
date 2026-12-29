% A MicroPost-specific showcase for mp-geom2d:
% geometry objects, transparent shading, and labels typeset by MicroTeX.
input geom2d;

gddU := 1cm;

beginfig(1);
  A = Point(0, 0);
  B = Point(5, 0);
  C = Point(1.5, 4);
  T = Triangle(A, B, C);
  M = Milieu(A, B);
  I = InscribedCircle(T);

  gddFill T withcolor AliceBlue;
  gddAlphaFill(I, Crimson, 0.22);
  gddDraw T withpen pencircle scaled 1.4bp withcolor MidnightBlue;
  gddDraw I withpen pencircle scaled 1bp withcolor Crimson;
  gddDraw Segment(A, M) dashed evenly;
  gddDrawPoint A;
  gddDrawPoint B;
  gddDrawPoint C;

  % Math labels via textext("$...$") and plain prose via textext("...")
  gddLabel.llft(textext("$A=(0,0)$"), A);
  gddLabel.lrt(textext("$B=(5,0)$"), B);
  gddLabel.top(textext("$C=(1.5,4)$"), C);
  gddLabel.bot(textext("Midpoint $M$"), M);
  label.top(textext("Area $= \frac{1}{2}\times 5\times 4 = 10$"),
            (2.5, -1.15) gddEnPlace);

  Fenetre(-2.6, -2.0, 7.4, 5.2);
endfig;
end;
