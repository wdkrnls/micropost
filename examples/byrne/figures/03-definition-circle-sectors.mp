% Circle divided into coloured sectors
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
angleScale := 2;
	pair O, A, B, C;
	O := (0, 0);
	A := dir(0) scaled 3u;
	B := dir(120) scaled 3u;
	C := dir(240) scaled 3u;
		draw byAngle(A, O, B, byred, SOLID_SECTOR);
		draw byAngle(B, O, C, byblue, SOLID_SECTOR);
		draw byAngle(C, O, A, byyellow, SOLID_SECTOR);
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
