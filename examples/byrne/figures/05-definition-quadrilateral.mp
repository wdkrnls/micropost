% Quadrilateral with coloured diagonals
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
pair A, B, C, D;
	A := (0, 0);
	B := (u, 1/2u);
	C := (-1/2u, -4/3u);
	D := (4/3u, -u);
		draw byLine(C, B)(byred, SOLID_LINE, REGULAR_WIDTH);
		draw byLine(A, D)(byblue, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(A, B, byyellow, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(A, C, byyellow, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(B, D, byyellow, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(C, D, byblack, SOLID_LINE, REGULAR_WIDTH);
		draw byNamedLineSeq(0)(BD,CD,AC,AB);
		draw byLabelsOnPolygon(A, B, D, C)(ALL_LABELS, 0);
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
