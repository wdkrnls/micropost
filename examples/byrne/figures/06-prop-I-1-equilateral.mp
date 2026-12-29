% Book I, Proposition 1: equilateral triangle construction
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
pair A, B, C;
	path P[];
	numeric r;
	r := 3/2u;
	A := (0, 0);
	B := (r, 0);
	P1 := fullcircle scaled 2r;
	P2 := fullcircle scaled 2r shifted B;
	C := P1 intersectionpoint P2;
		byLineDefine(A, B, byblack, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(B, C, byred, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(C, A, byyellow, SOLID_LINE, REGULAR_WIDTH);
		draw byNamedLineSeq(-1)(AB,CA,BC);
		draw byCircle.A(A, B, byblue, 0, 0, 1/2);
		draw byCircle.B(B, A, byred, 0, 0, 1/2);
		draw byLabelsOnPolygon(A, C, B)(ALL_LABELS, 1);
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
