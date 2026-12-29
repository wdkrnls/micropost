% Italian Game position from FEN
input mpchess;
string fen;
fen := "r1bqkbnr/pppp1ppp/2n5/4p3/2B1P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 3 3";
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
