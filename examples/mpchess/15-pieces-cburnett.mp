% Piece set: cburnett
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_pieces_theme("cburnett");
  init_backboard;
  draw backboard;
  draw chessboard_step(0);
endfig;
bye
