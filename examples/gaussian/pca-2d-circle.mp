% PCA correlation circle for the 2-D Gaussian dataset (100 points).
input pca2d;
beginfig(1);
  sp_correlation_circle(4cm, 2, 100*pTwoEig[0]/pTwoTot, 100*pTwoEig[1]/pTwoTot)
    (pTwoLoad, pTwoVar);
  label.top(textext("PCA correlation circle: 2-D Gaussian (100 points)") scaled 0.95,
            (0, 4.75cm));
endfig;
bye
