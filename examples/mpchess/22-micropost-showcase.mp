% MicroPost showcase: Ruy Lopez board with MicroTeX caption and arrows
input mpchess;
string fen;
fen := "r1bqkbnr/1ppp1ppp/p1n5/1B2p3/4P3/5N2/PPPP1PPP/RNBQK2R w KQkq - 0 4";
build_chessboard_from_fen(fen);
beginfig(1);
  set_backboard_width(7cm);
  set_coordinates_position("outside");
  set_white_player("White");
  set_black_player("Black");
  set_players_side;
  init_backboard;
  draw backboard;
  draw chessboard;
  draw_arrows((1,0.55,0))("f3--g5");
  draw_circles(red)("b5");
  label.top(textext("Ruy Lopez: $1.e4\ e5\ 2.Nf3\ Nc6\ 3.Bb5\ a6$") scaled 0.8,
            (4*get_square_dim, 8*get_square_dim + 1.2cm));
endfig;
bye
