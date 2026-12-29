% Position after a short PGN game; highlights the last move
input mpchess;
string game;
game := "1. e4 e5 2. Nf3 Nc6 3. Nxe5 Nxe5 4. Bb5 c6";
build_chessboards_from_pgn(game);
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_white_player("White");
  set_black_player("Black");
  init_backboard;
  draw backboard;
  show_last_move(6);
  draw chessboard_step(6);
endfig;
bye
