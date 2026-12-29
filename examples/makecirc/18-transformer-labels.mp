% Transformer with V1/V2/N1/N2 annotations (makecirc manual, figure 9)
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(18);
  transformer.a(origin,normal,0);

  junction.a(tf.a.ps-(1cm,0),"1a")(top);
  junction.b(tf.a.pi-(1cm,0),"1b")(bot);
  junction.c(tf.a.ss+(1cm,0),"2a")(top);
  junction.d(tf.a.si+(1cm,0),"2b")(bot);

  wire(tf.a.ps,J.a,nsq);
  wire(tf.a.pi,J.b,nsq);
  wire(tf.a.ss,J.c,nsq);
  wire(tf.a.si,J.d,nsq);

  puttext.bot("$N_1$",tf.a.pi);
  puttext.bot("$N_2$",tf.a.si);
  ctext.lft(J.a,J.b,"$V_1$",witharrow);
  ctext(J.c,J.d,"$V_2$",noarrow);
endfig;
bye
