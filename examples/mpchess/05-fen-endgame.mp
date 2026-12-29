% Pawn endgame from FEN
input mpchess;
string fen;
fen := "8/5k2/4p3/3pP3/3P4/5K2/8/8 w - - 0 1";
build_chessboard_from_fen(fen);
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_white_player("White");
  set_black_player("Black");
  init_backboard;
  draw backboard;
  draw chessboard;

endfig;
bye
