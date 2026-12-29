% Definition of an angle: coloured angle at a vertex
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
	A := (0, 0);
	B := (2/3u, 2/3u);
	C := (u, ypart(A));
		byAngleDefine(B, A, C, byyellow, SOLID_SECTOR);
		draw byNamedAngleResized();
		byLineDefine(A, B, byblue, SOLID_LINE, REGULAR_WIDTH);
		byLineDefine(A, C, byred, SOLID_LINE, REGULAR_WIDTH);
		draw byNamedLineSeq(0)(AC,AB);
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
