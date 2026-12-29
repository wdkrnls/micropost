% Book I, Proposition 2: copy a straight line
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
pair A, B, C, D, E, F;
path P[];
numeric r[];
A := (0, 0);
B := (-3/5u, -3/5u);
C := (-2u, -1/3u);
r1 := abs(A-B);
D := (fullcircle scaled 2r1 shifted A) intersectionpoint (fullcircle scaled 2r1 shifted B);
r2 := abs(B-C);
r3 := r1 + r2;
P1 := fullcircle scaled 2r2 shifted B;
P2 := fullcircle scaled 2r3 shifted D;
E := (D -- 10[D, B]) intersectionpoint P1;
F := (D -- 10[D, A]) intersectionpoint P2;
byLineDefine(A, B, byblack, DASHED_LINE, REGULAR_WIDTH);
byLineDefine(B, C, byblack, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, D, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(D, A, byred, SOLID_LINE, REGULAR_WIDTH); % improvement: change style of either BD or DA
byLineDefine(B, E, byyellow, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(A, F, byblue, SOLID_LINE, REGULAR_WIDTH);
draw byNamedLineSeq(0)(AB,BC);
draw byNamedLineSeq(0)(BE,BD,DA,AF);
draw byCircle.A(D, E, byred, 0, 0, 1/2);
draw byCircle.B(B, C, byblue, 0, 0, -1/2);
draw byLabelsOnPolygon(E, D, A, F)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 1);
draw byLabelsOnPolygon(E, B, C)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 1);
draw byLabelsOnCircle(C)(B);
draw byLabelsOnCircle(E, F)(A);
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
