% Tactical puzzle position from FEN
input mpchess;
string fen;
fen := "r3k2r/Pppp1ppp/1b3nbN/nP6/BBP1P3/q4N2/Pp1P2PP/R2Q1RK1 w kq - 0 1";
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
