% Circle with coloured diameters and radii
% Adapted from byrne-euclid's byrne-en-latex.tex (CC-BY-SA 4.0) for byrne.mp.
input byrne;
u := 1cm;

picture byrnefig;
byrnefig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
pair O, A, B, C, D, E;
	numeric r;
	r := 1/2u;
	O := (0, 0);
	A := dir(0) scaled r;
	B := dir(60) scaled r;
	C := dir(130) scaled r;
	D := dir(180) scaled r;
	E := dir(-60) scaled r;
		draw byLine(O, B)(byblack, SOLID_LINE, REGULAR_WIDTH);
		draw byLine(O, C)(byred, SOLID_LINE, REGULAR_WIDTH);
		draw byLine(O, E)(byyellow, SOLID_LINE, REGULAR_WIDTH);
		draw byLine(D, A)(byblue, SOLID_LINE, REGULAR_WIDTH);
		draw byCircleR(O, r, byred, 0, 0, 0);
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
