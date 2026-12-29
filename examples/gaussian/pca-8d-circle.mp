% PCA correlation circle for the 10 x 8 Gaussian dataset (first two PCs).
input gaussian8;
beginfig(1);
  sp_correlation_circle(4cm, gEP, 100*gEEig[0]/gETot, 100*gEEig[1]/gETot)
    (gELoad, gEVar);
  label.top(textext("PCA correlation circle: 10 individuals x 8 variables") scaled 0.95,
            (0, 4.75cm));
endfig;
bye
