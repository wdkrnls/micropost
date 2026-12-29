% Main figure state for the right triangle example; shared by all inline snippets.
input byrne;
textLabels := false;

picture mainfig;
mainfig := image(
  startMainPictureMode;
  projectionAngle := (0, 0, 0);
  linecap := butt;
  scaleFactor := 1;
  pair A, B, C;
  A := (0, 0);
  B := (0, 2cm);
  C := (3cm, 0);
  byAngleDefine(C, B, A, byyellow, 0);
  byAngleDefine(B, A, C, byblue, 0);
  byAngleDefine(A, C, B, byred, 0);
  byLineDefine(A, B, byred, SOLID_LINE, REGULAR_WIDTH);
  byLineDefine(B, C, byblue, SOLID_LINE, REGULAR_WIDTH);
  byLineDefine(C, A, byyellow, SOLID_LINE, REGULAR_WIDTH);
  scaleFactor := 1/3;
  generateAngleSynonyms;
  generateCircleSynonyms;
  generateLineSynonyms;
  stopMainPictureMode;
);
scaleFactor := 1/3;
