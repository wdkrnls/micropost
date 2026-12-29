% Three-state nondeterministic automaton with dashed and bold transitions.
input automata;
beginfig(1);
  size := 13;
  spacing := (80,55);
  matrix.a(2,2);
  node.a[0][0](btex $q_0$ etex);
  node.a[0][1](btex $q_1$ etex);
  with border(double) node.a[1][1](btex $q_2$ etex);
  node.a[1][0]("");

  incoming.lft(0.5, btex $\varepsilon$ etex) (a[0][0]) 180;
  arrow.bot(0.5, btex $a$ etex) (a[0][0],a[0][1]) a[0][0].c..a[0][1].c;
  arrow.bot(0.5, btex $b$ etex) (a[0][1],a[1][1]) a[0][1].c..a[1][1].c;
  arrow_bold.rt(0.5, btex $b$ etex) (a[1][0],a[1][1]) a[1][0].c..a[1][1].c;
  arrow_dash.top(0.5, btex $a$ etex) (a[0][0],a[1][0]) a[0][0].c..a[1][0].c;
  loop.top(0.5, btex $b$ etex) (a[0][1]) 90;
  loop.bot(0.5, btex $a$ etex) (a[1][1]) -90;
endfig;
end;
