% Empty board with coordinates outside (BlueLichess default)
input mpchess;
beginfig(1);
  set_backboard_width(6cm);
  set_coordinates_position("outside");
  init_backboard;
  draw backboard;
endfig;
bye
