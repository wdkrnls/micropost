% Initial position with players
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_white_player("White");
  set_black_player("Black");
  init_backboard;
  draw backboard;
  draw chessboard;
endfig;
bye
