% Book I, Proposition 5: isosceles triangle and external angles
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
angleScale := 5/6;
pair A, B, C, D, E;
A := (0, 0);
B := A shifted (u, -2u);
C := B xscaled -1;
D := 9/5[A,B];
E := 9/5[A,C];
byAngleDefine(B, A, C, byblack, SOLID_SECTOR);
byAngleDefine(A, B, C, byblue, SOLID_SECTOR);
byAngleDefine(B, C, A, byblue, SOLID_SECTOR);
byAngleDefine(C, B, E, byyellow, SOLID_SECTOR);
byAngleDefine(D, C, B, byyellow, SOLID_SECTOR);
byAngleDefine(B, D, C, byred, SOLID_SECTOR);
byAngleDefine(C, E, B, byred, SOLID_SECTOR);
byAngleDefine(E, B, D, byblack, ARC_SECTOR);
byAngleDefine(D, C, E, byblack, ARC_SECTOR);
draw byNamedAngleResized(BAC,ABC,BCA,CBE,DCB,BDC,CEB);
byLineDefine(B, D, byyellow, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(C, E, byyellow, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, E, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(C, D, byblue, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(A, B, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(A, C, byred, SOLID_LINE, REGULAR_WIDTH);
byLineDefine(B, C, byblack, SOLID_LINE, REGULAR_WIDTH);
draw byNamedLineSeq(0)(CD,noLine,BC,noLine,BE,CE,AC,AB,BD);
label.top(btex A etex, A);
label.lft(btex C etex, C);
label.rt(btex B etex, B);
label.lft(btex E etex, E);
label.rt(btex D etex, D);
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
