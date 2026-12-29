% Surface: rectangle with coloured faces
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
	A := (0, 0);
	B := (5/2u, ypart(A));
	C := (xpart(A), -2u);
	D := (xpart(B), ypart(C));
	E := 1/2[A, C];
	F := 1/2[B, D];
		draw byPolygon(A,B,F,E)(byred);
		draw byPolygon(C,D,F,E)(byblue);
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
