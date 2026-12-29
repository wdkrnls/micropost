% Node borders and half/solid fillings with colours.
input automata;
beginfig(1);
  size := 15;
  spacing := (86,58);
  matrix.s(2,3);
  node_solid.s[0][0]("");
  node_bold.s[0][1]("");
  node_dash.s[0][2]("");
  border := double; filling := solid; fillingcolor := light.red;
  node.s[1][0]("");
  border := solid; filling := lefthalf; fillingcolor := light.blue;
  node.s[1][1]("");
  border := solid; filling := righthalf; fillingcolor := light.green;
  node.s[1][2]("");
  label.top(textext("Borders and fillings") scaled 0.8, (86, 58));
endfig;
end;
