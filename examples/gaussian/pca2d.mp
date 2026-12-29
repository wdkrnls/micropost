% pca2d.mp -- PCA of the 2-column 100-point Gaussian dataset in gaussian.mp
if known pcaTwoLoaded: endinput fi;
numeric pcaTwoLoaded;
pcaTwoLoaded := 1;

input statplots;
input gaussian;

numeric pTwoN; pTwoN := gN;
numeric pTwoP; pTwoP := 2;
numeric pTwoX[][];
for i = 0 upto pTwoN-1:
  pTwoX[i][0] := gX[i+1];
  pTwoX[i][1] := gY[i+1];
endfor;

numeric pTwoZ[][], pTwoMean[], pTwoSd[], pTwoR[][], pTwoV[][], pTwoEig[];
numeric pTwoLoad[][], pTwoScore[][];
numeric pTwoTot;
string pTwoVar[], pTwoPC[];
pTwoVar[0] := "$x$";
pTwoVar[1] := "$y$";
pTwoPC[0] := "PC1";
pTwoPC[1] := "PC2";

sp_pca(pTwoN, pTwoP)(pTwoX, pTwoZ, pTwoMean, pTwoSd, pTwoR, pTwoV, pTwoEig, pTwoLoad, pTwoScore);
pTwoTot := 0;
for j = 0 upto pTwoP-1:
  pTwoTot := pTwoTot + pTwoEig[j];
endfor;

endinput
