% DFA accepting binary strings ending in 01, with a MicroTeX caption.
input automata;
beginfig(1);
  size := 14;
  spacing := (95,70);
  matrix.a(2,2);
  node.a[0][0](btex $q_0$ etex);
  node.a[0][1](btex $q_1$ etex);
  with border(double) node.a[1][1](btex $q_2$ etex);

  incoming.lft(0.5, btex $start$ etex) (a[0][0]) 180;
  loop.top(0.5, btex $1$ etex) (a[0][0]) 90;
  arrow.bot(0.5, btex $0$ etex) (a[0][0],a[0][1])
    a[0][0].c..((0,-20) shifted 0.5[a[0][0].c,a[0][1].c])..a[0][1].c;
  loop.top(0.5, btex $0$ etex) (a[0][1]) 90;
  arrow.lft(0.5, btex $1$ etex) (a[0][1],a[1][1]) a[0][1].c..a[1][1].c;
  arrow.rt(0.5, btex $0$ etex) (a[1][1],a[0][1])
    a[1][1].c..((22,0) shifted 0.5[a[0][1].c,a[1][1].c])..a[0][1].c;
  arrow.bot(0.5, btex $1$ etex) (a[1][1],a[0][0]) a[1][1].c..a[0][0].c;
  label.top(textext("DFA accepting binary strings ending in $01$") scaled 0.8,
            (47, 58));
endfig;
end;
