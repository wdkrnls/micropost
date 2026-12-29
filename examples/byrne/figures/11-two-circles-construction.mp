% Two-circle construction with dotted auxiliary lines
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
numeric r[], d;
pair A, B, C, D, E, LI, LII, LIII, LIV, LV, LVI;
path q[];
r1 := 2u;
r2 := 4/3u;
r3 := (1/2)*(r1+r2);
d := 1/3u;
A := (0, 0);
B := A shifted (r3, 0);
q1 := (fullcircle scaled 2r1) shifted A;
q2 := (fullcircle scaled 2r2) shifted B;
C := q1 intersectionpoint q2;
D := point 11/2 of q1;
E := point 3/4 of q2;
LI := (xpart(point 0 of q2), ypart(point 6 of q1) - 1/2d);
LII := LI shifted (-r3, 0);
LIII := LI shifted (0, -d);
LIV := LIII shifted (-r2, 0);
LV := LIII shifted (0, -d);
LVI := LV shifted (-r1, 0);
draw byCircle.A(A, D, byblue, 0, 0, 0);
byLineDefine(A, D, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, E, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(A, B, byblack, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, C, byyellow, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(C, A, byyellow, DASHED_LINE, REGULAR_WIDTH);
draw byNamedLineSeq(0)(BC,CA);
draw byNamedLineSeq(0)(AD,AB,BE);
draw byLineWithName (LII, LI, byblack, 1, 0)(L');
draw byLineWithName (LIV, LIII, byred, 1, 0)(L'');
draw byLineWithName (LVI, LV, byblue, 1, 0)(L''');
draw byCircle.B(B, E, byred, 0, 0, 0);
draw byLabelsOnPolygon(D, A, C)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
draw byLabelsOnPolygon(E, B, A)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
draw byLabelsOnPolygon(A, C, B)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
draw byLabelsOnCircle(D)(A);
draw byLabelsOnCircle(E)(B);
draw byLabelLine(0)(L', L'', L''');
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
