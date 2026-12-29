% A classic Venn diagram whose labels are typeset by MicroTeX.
prologues := 0;

beginfig(1);
  path cA, cB;
  cA := fullcircle scaled 4cm shifted (-0.8cm, 0);
  cB := fullcircle scaled 4cm shifted ( 0.8cm, 0);

  % fill the two discs
  picture discs, lens;
  discs := image(
    fill cA withcolor (0.86, 0.92, 1.00);
    fill cB withcolor (0.86, 1.00, 0.92);
  );
  draw discs;

  % shade the intersection with a clipped copy of B inside A
  lens := image(
    fill cB withcolor (0.68, 0.84, 0.98);
  );
  clip lens to cA;
  draw lens;

  % outlines
  draw cA withpen pencircle scaled 1.4bp withcolor (0.12, 0.28, 0.62);
  draw cB withpen pencircle scaled 1.4bp withcolor (0.12, 0.52, 0.34);

  % MicroTeX labels (btex ... etex); sizes are in TeX points
  label.top(btex $A$ etex, (-2.2cm, 2.05cm));
  label.top(btex $B$ etex, ( 2.2cm, 2.05cm));
  label(btex $A\cap B$ etex, origin);
  label.bot(btex $A\cup B$ etex, (0, -2.5cm));
  label(btex $\lvert A\rvert + \lvert B\rvert - \lvert A\cap B\rvert = \lvert A\cup B\rvert$ etex,
        (0, -3.35cm));
endfig;
end;
