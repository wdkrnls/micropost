% Standardized data heatmap: 10 individuals (rows) x 8 variables (columns).
input gaussian8;
beginfig(1);
  numeric zlim;
  zlim := spMaxAbs(gEN, gEP)(gEZ);
  zlim := ceiling(zlim * 2) / 2;
  if zlim < 0.5: zlim := 0.5; fi;
  sp_heatmap(gEN, gEP, 1.05cm, 0.72cm, -zlim, zlim, 2,
             "8-D Gaussian: 10 individuals x 8 standardized variables (z-scores)")
    (gEZ, gEInd, gEVar);
endfig;
bye
