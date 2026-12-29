% Variables vs principal components heatmap for the 2-D Gaussian dataset.
input pca2d;
beginfig(1);
  numeric lim;
  lim := spMaxAbs(2, 2)(pTwoLoad);
  if lim = 0: lim := 1; fi;
  sp_heatmap(2, 2, 1.9cm, 1.25cm, -lim, lim, 2,
             "Variable-PC correlations (2-D Gaussian, 100 points)")
    (pTwoLoad, pTwoVar, pTwoPC);
endfig;
bye
