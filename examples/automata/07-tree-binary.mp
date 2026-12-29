% Binary tree layout via tree.<name>(levels, arity).
input automata;
beginfig(1);
  size := 8;
  spacing := (38,42);
  tree.t(3,2);
  for i := 0 upto 2:
    for j := 0 upto 2**i - 1:
      node.t[i][j]("");
    endfor;
  endfor;
  for i := 0 upto 1:
    for j := 0 upto 2**i - 1:
      arrow.bot(0.5, "") (t[i][j],t[i+1][2j]) t[i][j].c..t[i+1][2j].c;
      arrow.bot(0.5, "") (t[i][j],t[i+1][2j+1]) t[i][j].c..t[i+1][2j+1].c;
    endfor;
  endfor;
endfig;
end;
