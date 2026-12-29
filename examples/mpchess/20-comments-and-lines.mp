% Positional comment and variation lines
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  init_backboard;
  draw backboard;
  draw chessboard_step(0);
  draw_comment("?!","c7");
  draw_white_main_lines("e4","d4","Nf3","Nc3");
  draw_black_main_lines("a5","Nc6","d5");
endfig;
bye
