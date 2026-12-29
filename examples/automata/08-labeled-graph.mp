% Labeled graph with curved edges and an enclosure highlighting a subset.
input automata;
beginfig(1);
  size := 12;
  put.va((30,90));
  put.vb((110,125));
  put.vc((190,90));
  put.vd((155,25));
  put.ve((65,25));
  node.va(btex $v_1$ etex);
  node.vb(btex $v_2$ etex);
  node.vc(btex $v_3$ etex);
  node.vd(btex $v_4$ etex);
  node.ve(btex $v_5$ etex);
  arrow.bot(0.5, btex $a$ etex) (va,vb) va.c..vb.c;
  arrow.bot(0.5, btex $b$ etex) (vb,vc) vb.c..vc.c;
  arrow.top(0.5, btex $c$ etex) (vc,va)
    vc.c..((0,35) shifted 0.5[va.c,vc.c])..va.c;
  arrow_dash.rt(0.5, btex $d$ etex) (va,vd) va.c..vd.c;
  arrow_bold.bot(0.5, btex $e$ etex) (vd,ve) vd.c..ve.c;
  arrow.bot(0.5, btex $f$ etex) (ve,va) ve.c..va.c;
  style := solid; enclosuremargin := 12; enclosurecolor := light.blue;
  enclose vd.c--ve.c--va.c--cycle;
endfig;
end;
