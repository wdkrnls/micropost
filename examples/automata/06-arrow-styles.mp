% Arrow styles: solid, bold, dashed, bolddashed.
input automata;
beginfig(1);
  size := 12;
  spacing := (78,0);
  matrix.m(1,5);
  node.m[0][0](btex $q_0$ etex);
  node.m[0][1](btex $q_1$ etex);
  node.m[0][2](btex $q_2$ etex);
  node.m[0][3](btex $q_3$ etex);
  with border(double) node.m[0][4](btex $q_4$ etex);
  arrow.bot(0.5, btex $a$ etex) (m[0][0],m[0][1]) m[0][0].c..m[0][1].c;
  arrow_bold.top(0.5, btex $b$ etex) (m[0][1],m[0][2]) m[0][1].c..m[0][2].c;
  arrow_dash.bot(0.5, btex $c$ etex) (m[0][2],m[0][3]) m[0][2].c..m[0][3].c;
  arrow_bolddash.top(0.5, btex $d$ etex) (m[0][3],m[0][4]) m[0][3].c..m[0][4].c;
endfig;
end;
