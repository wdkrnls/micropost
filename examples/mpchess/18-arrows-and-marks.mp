% Coloured squares, arrows, circles and crosses
input mpchess;
init_chessboard;
beginfig(1);
  set_backboard_width(8cm);
  set_coordinates_position("outside");
  set_color_theme("GreenLichess");
  set_board_type("pyramidal");
  init_backboard;
  draw backboard;
  color_square(red)("b5");
  color_square(red)("a6","c5");
  clear_areas("a1-b7","f1-g2");
  clear_files("c","e");
  clear_ranks("1","7");
  draw chessboard_step(0);
  draw_arrows(red)("f7-|d6");
  draw_arrows(red)("g1--h3");
  draw_circles(red)("e6","a5");
  draw_crosses(blue)("f6","b2");
endfig;
bye
