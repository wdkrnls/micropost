% gaussian8.mp -- deterministic 10 x 8 Gaussian dataset and its PCA
%
% Eight standardized variables in two correlated blocks:
%   V1..V4: pairwise correlation 0.7   (V_j = sqrt(0.7) F_A + sqrt(0.3) eps_j)
%   V5..V8: pairwise correlation 0.45  (V_j = sqrt(0.45) F_B + sqrt(0.55) eps_j)
% Cross-block correlations are zero.  Ten observations (individuals), fixed
% randomseed, Box-Muller generation.  The PCA is computed on the correlation
% matrix by sp_pca() from statplots.mp.

if known gaussianEightLoaded: endinput fi;
numeric gaussianEightLoaded;
gaussianEightLoaded := 1;

input statplots;

numeric gEN;    gEN := 10;        % observations (individuals)
numeric gEP;    gEP := 8;         % variables
numeric gESeed; gESeed := 2718;

numeric gEX[][];      % raw data, 10 x 8
numeric gEZ[][];      % standardized data, 10 x 8
numeric gEMean[];     % variable means
numeric gESd[];       % variable sample standard deviations
numeric gER[][];      % correlation matrix (diagonalized in place)
numeric gEV[][];      % eigenvectors (columns)
numeric gEEig[];      % eigenvalues, descending
numeric gELoad[][];   % variable-PC correlations (loadings)
numeric gEScore[][];  % PC scores, 10 x 8
numeric gETot;        % total variance (sum of eigenvalues)
string gEVar[];       % V1..V8
string gEInd[];       % I1..I10
string gEPC[];        % PC1..PC8

numeric gENorm[];
numeric gEua, gEub, gErr, gEth, gEFa, gEFb;
randomseed := gESeed;
for i = 0 upto gEN-1:
  % 10 independent standard normals: 5 Box-Muller pairs
  for k = 0 step 2 until 9:
    gEua := 1 - uniformdeviate 1;
    if gEua <= 0: gEua := 0.000001; fi;
    gEub := uniformdeviate 1;
    gErr := sqrt(-2 * (mlog(gEua) / 256));
    gEth := 360 * gEub;
    gENorm[k] := gErr * cosd(gEth);
    gENorm[k+1] := gErr * sind(gEth);
  endfor;
  gEFa := gENorm[0];   % latent factor A
  gEFb := gENorm[1];   % latent factor B
  for j = 0 upto 3:
    gEX[i][j] := sqrt(0.7) * gEFa + sqrt(0.3) * gENorm[2+j];
  endfor;
  for j = 4 upto 7:
    gEX[i][j] := sqrt(0.45) * gEFb + sqrt(0.55) * gENorm[2+j];
  endfor;
endfor;

for j = 0 upto gEP-1:
  gEVar[j] := "$V_" & decimal(j+1) & "$";
  gEPC[j] := "PC" & decimal(j+1);
endfor;
for i = 0 upto gEN-1:
  gEInd[i] := "I" & decimal(i+1);
endfor;

sp_pca(gEN, gEP)(gEX, gEZ, gEMean, gESd, gER, gEV, gEEig, gELoad, gEScore);
gETot := 0;
for j = 0 upto gEP-1:
  gETot := gETot + gEEig[j];
endfor;

endinput
