% Theme: PinkPyramidalLichess
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_color_theme("PinkPyramidalLichess");
  init_backboard;
  draw backboard;
  draw chessboard_step(0);
endfig;
bye
