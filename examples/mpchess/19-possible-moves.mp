% Show the legal moves of a piece (pawn e2)
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  init_backboard;
  draw backboard;
  draw chessboard_step(0);
  set_possible_moves_color(0.4[red,black]);
  show_possible_moves("e2");
endfig;
bye
