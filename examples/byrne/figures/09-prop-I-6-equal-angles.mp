% Triangle with equal angles (Book I, Proposition 6 figure)
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
pair A, B, C, D, E, F, G, H;
A := (0, 0);
B := A shifted (4u, 0);
C := A shifted (u, 3u);
D := C shifted (7/4u, 0);
E := 1/2[C, D] yscaled -0.7;
F := E shifted (0, -2u);
G := 5/4[A, E];
H := 5/4[A, F];
byAngleDefine.C(B, C, A, byblack, SOLID_SECTOR);
byAngleDefine(D, C, B, byred, SOLID_SECTOR);
byAngleDefine.D(A, D, B, byyellow, SOLID_SECTOR);
byAngleDefine(C, D, A, byblue, SOLID_SECTOR);
byAngleDefine(B, F, H, byblack, SOLID_SECTOR);
byAngleDefine(B, F, E, byred, SOLID_SECTOR);
byAngleDefine(B, E, G, byyellow, SOLID_SECTOR);
byAngleDefine(G, E, F, byblue, SOLID_SECTOR);
draw byNamedAngleResized();
draw byLine(C, D, byblack, DASHED_LINE, REGULAR_WIDTH);
draw byLine(E, F, byblack, DASHED_LINE, REGULAR_WIDTH);
draw byLine(A, B, byblack, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, C, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(C, A, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, D, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(D, A, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, E, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(E, A, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, F, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(F, A, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(E, G, byred, DASHED_LINE, REGULAR_WIDTH);
byLineDefine(F, H, byred, DASHED_LINE, REGULAR_WIDTH);
draw byNamedLine(EG,FH);
draw byNamedLineSeq(0)(BC,CA,EA,BE);
draw byNamedLineSeq(0)(BD,DA,FA,BF);
byPointLabelDefine(F, "C");
byPointLabelDefine(E, "D");
draw byLabelsOnPolygon(F, A, C, D, B, F, noPoint)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
draw byLabelsOnPolygon(A, E, B)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
draw byLabelsOnPolygon(H, F, A)(OMIT_FIRST_LABEL+OMIT_LAST_LABEL, 0);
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
