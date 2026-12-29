% Initial/final arrows, loops, and incoming/outgoing edges.
input automata;
beginfig(1);
  size := 12;
  put.s((0,0));
  put.m((115,0));
  put.f((230,0));
  node.s(btex $s$ etex);
  node.m(btex $m$ etex);
  with border(double) node.f(btex $f$ etex);
  incoming.lft(0.5, "") (s) 180;
  arrow.bot(0.5, btex $a$ etex) (s,m) s.c..m.c;
  arrow.top(0.5, btex $b$ etex) (m,f) m.c..f.c;
  outgoing.rt(0.5, "") (f) 0;
  loop.bot(0.5, btex $c$ etex) (m) -90;
endfig;
end;
