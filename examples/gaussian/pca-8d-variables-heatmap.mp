% Variables vs all eight principal components heatmap for the 8-D dataset.
input gaussian8;
beginfig(1);
  numeric lim;
  lim := spMaxAbs(gEP, gEP)(gELoad);
  if lim = 0: lim := 1; fi;
  sp_heatmap(gEP, gEP, 1.12cm, 0.78cm, -lim, lim, 2,
             "8-D Gaussian: variables vs synthetic PCs (correlations)")
    (gELoad, gEVar, gEPC);
endfig;
bye
