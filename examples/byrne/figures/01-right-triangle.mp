% Right triangle with coloured sides and angles (from byrne-latex.tex)
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
  angleSize := 1cm;
  pair A, B, C;
  A := (0, 0);
  B := (0, 2cm);
  C := (3cm, 0);
  byAngleDefine(C, B, A, byyellow, 0);
  byAngleDefine(B, A, C, byblue, 0);
  byAngleDefine(A, C, B, byred, 0);
  draw byNamedAngleResized();
  byLineDefine(A, B, byred, SOLID_LINE, REGULAR_WIDTH);
  byLineDefine(B, C, byblue, SOLID_LINE, REGULAR_WIDTH);
  byLineDefine(C, A, byyellow, SOLID_LINE, REGULAR_WIDTH);
  draw byNamedLineSeq(0)(AB,BC,CA);
  draw byLabelsOnPolygon(A, B, C)(ALL_LABELS, 0);
  scaleFactor := 1/3;
  generateAngleSynonyms;
  generateCircleSynonyms;
  generateLineSynonyms;
  stopMainPictureMode;
);

beginfig(1);
  draw byrnefig;
endfig;
bye
