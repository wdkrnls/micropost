% Coordinates outside and player names on the side
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_players_side;
  set_white_player("White");
  set_black_player("Black");
  init_backboard;
  draw backboard;
  draw chessboard_step(0);
endfig;
bye
