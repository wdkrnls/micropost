% Deterministic finite automaton accepting binary strings with an even number of 1s.
input automata;
beginfig(1);
  size := 14;
  spacing := (90,0);
  matrix.a(1,2);
  node.a[0][0](btex $q_0$ etex);
  with border(double) node.a[0][1](btex $q_1$ etex);

  incoming.lft(0.5, "") (a[0][0]) 180;
  loop.bot(0.6, btex $0$ etex) (a[0][0]) -90;
  loop.bot(0.6, btex $0$ etex) (a[0][1]) -90;
  arrow.bot(0.5, btex $1$ etex) (a[0][0],a[0][1])
    a[0][0].c..((0,-24) shifted 0.5[a[0][0].c,a[0][1].c])..a[0][1].c;
  arrow.top(0.5, btex $1$ etex) (a[0][1],a[0][0])
    a[0][1].c..((0,24) shifted 0.5[a[0][0].c,a[0][1].c])..a[0][0].c;
endfig;
end;
