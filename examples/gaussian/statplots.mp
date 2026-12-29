% statplots.mp -- small PCA and statistical-heatmap toolkit in plain MetaPost
%
% Provides:
%   sp_pca(n, p)(X, Z, MEAN, SD, R, V, EIG, LOAD, SCORE)
%       standardizes n x p data X (columns centered and scaled to unit
%       sample variance), forms the correlation matrix, diagonalizes it with
%       Jacobi rotations, sorts eigenvalues descending, and returns the
%       standardized data Z, the variable-PC correlations LOAD = sqrt(EIG)*V,
%       and the PC scores SCORE = Z*V.
%   sp_heatmap(rows, cols, cw, ch, vmin, vmax, ndig, title)(M, RL, CL)
%       tiled heatmap with numeric values, row/column labels, title and
%       color scale bar: solid blue (low) -> neutral grey (middle) ->
%       solid orange (high).
%   sp_correlation_circle(radius, p, pctOne, pctTwo)(LOAD, NAMES)
%       unit correlation circle with radial arrows to variable loadings.
%   spColor(v, lo, hi), spFmt(v, digits), spMaxAbs(rows, cols)(M)

if known statplotsloaded: endinput fi;
numeric statplotsloaded;
statplotsloaded := 1;

% ---- palette ---------------------------------------------------------------
color spLowC, spMidC, spHighC, spTextC, spAxisC, spGridC;
spLowC  := (0.000, 0.447, 0.698);  % Okabe-Ito blue #0072B2, low end
spMidC  := (0.949, 0.949, 0.949);  % light neutral grey #F2F2F2, middle
spHighC := (0.835, 0.369, 0.000);  % Okabe-Ito vermillion/orange #D55E00, high end
spTextC := (1, 1, 1);
spAxisC := (0.20, 0.20, 0.20);
spGridC := (0.86, 0.86, 0.86);

color spPalette[];
spPalette[0] := (0.10, 0.35, 0.78);   % blue
spPalette[1] := (0.90, 0.45, 0.05);   % orange
spPalette[2] := (0.15, 0.60, 0.35);   % green
spPalette[3] := (0.60, 0.25, 0.70);   % purple
spPalette[4] := (0.80, 0.15, 0.25);   % red
spPalette[5] := (0.08, 0.58, 0.72);   % teal
spPalette[6] := (0.55, 0.35, 0.15);   % brown
spPalette[7] := (0.85, 0.33, 0.63);   % magenta

% ---- small numeric/string helpers -----------------------------------------
vardef spColor(expr v, lo, hi) =
  save t;
  numeric t;
  if hi = lo:
    t := 0.5;
  else:
    t := (v - lo) / (hi - lo);
  fi;
  if t < 0: t := 0; elseif t > 1: t := 1; fi;
  if t <= 0.5:
    t := 2 * t;
    t[spLowC, spMidC]
  else:
    t := 2 * (t - 0.5);
    t[spMidC, spHighC]
  fi
enddef;

% readable text/border colour for a filled cell: white on dark fills, dark on light fills
vardef spLabelColor(expr c) =
  save lum;
  numeric lum;
  lum := 0.299*redpart(c) + 0.587*greenpart(c) + 0.114*bluepart(c);
  if lum < 0.58: (1, 1, 1) else: (0.12, 0.12, 0.12) fi
enddef;

% fixed number of decimals, e.g. spFmt(-0.5, 2) = "-0.50"
vardef spFmt(expr v, d) =
  save r, i, dot, scale;
  numeric r, i, dot, scale;
  string s;
  scale := 10 ** d;
  r := round(v * scale) / scale;
  if abs(r) < 0.5 / scale: r := 0; fi;
  s := decimal(r);
  dot := 0;
  for i = 1 upto length(s):
    if substring(i-1, i) of s = ".":
      dot := i;
    fi;
  endfor;
  if dot = 0:
    s := s & ".";
    dot := length(s);
  fi;
  for i = dot+1 upto dot+d:
    if i > length(s):
      s := s & "0";
    fi;
  endfor;
  if length(s) > dot + d:
    s := substring(0, dot+d) of s;
  fi;
  s
enddef;

vardef spMaxAbs(expr rows, cols)(suffix M) =
  save i, j, v, m;
  numeric i, j, v, m;
  m := 0;
  for i = 0 upto rows-1:
    for j = 0 upto cols-1:
      v := abs(M[i][j]);
      if v > m: m := v; fi;
    endfor;
  endfor;
  m
enddef;

% ---- PCA on the correlation matrix ----------------------------------------
def sp_pca(expr n, p)(suffix X, Z, MEAN, SD, R, V, EIG, LOAD, SCORE) =
  begingroup
    save i, j, k, s, sweep, maxv, ip, iq, theta, cc, ss;
    save app, aqq, apq, akp, akq, tmp, tmpv, vp, vq;
    numeric i, j, k, sweep, maxv, ip, iq, theta, cc, ss;
    numeric s, app, aqq, apq, akp, akq, tmp, tmpv, vp, vq;

    % column means, sample standard deviations, standardized data Z
    for j = 0 upto p-1:
      MEAN[j] := 0;
      for i = 0 upto n-1:
        MEAN[j] := MEAN[j] + X[i][j];
      endfor;
      MEAN[j] := MEAN[j] / n;
      SD[j] := 0;
      for i = 0 upto n-1:
        SD[j] := SD[j] + (X[i][j] - MEAN[j]) * (X[i][j] - MEAN[j]);
      endfor;
      SD[j] := sqrt(SD[j] / (n - 1));
      if SD[j] = 0: SD[j] := 1; fi;
      for i = 0 upto n-1:
        Z[i][j] := (X[i][j] - MEAN[j]) / SD[j];
      endfor;
    endfor;

    % correlation matrix R = Z^T Z / (n-1)
    for j = 0 upto p-1:
      for k = 0 upto p-1:
        s := 0;
        for i = 0 upto n-1:
          s := s + Z[i][j] * Z[i][k];
        endfor;
        R[j][k] := s / (n - 1);
      endfor;
    endfor;

    % eigenvectors V = identity; R is rotated in place to diagonal
    for j = 0 upto p-1:
      for k = 0 upto p-1:
        if j = k: V[j][k] := 1; else: V[j][k] := 0; fi;
      endfor;
    endfor;

    % Jacobi eigenvalue algorithm for the symmetric matrix R
    for sweep = 0 upto 60:
      maxv := 0; ip := 0; iq := 1;
      for j = 0 upto p-1:
        for k = j+1 upto p-1:
          if abs(R[j][k]) > maxv:
            maxv := abs(R[j][k]);
            ip := j;
            iq := k;
          fi;
        endfor;
      endfor;
      exitif maxv < 0.0000000001;
      app := R[ip][ip];
      aqq := R[iq][iq];
      apq := R[ip][iq];
      theta := 0.5 * angle((aqq - app, 2 * apq));
      cc := cosd(theta);
      ss := sind(theta);
      for k = 0 upto p-1:
        if (k <> ip) and (k <> iq):
          akp := R[k][ip];
          akq := R[k][iq];
          R[k][ip] := cc * akp - ss * akq;
          R[ip][k] := R[k][ip];
          R[k][iq] := ss * akp + cc * akq;
          R[iq][k] := R[k][iq];
        fi;
      endfor;
      R[ip][ip] := cc*cc*app - 2*cc*ss*apq + ss*ss*aqq;
      R[iq][iq] := ss*ss*app + 2*cc*ss*apq + cc*cc*aqq;
      R[ip][iq] := 0;
      R[iq][ip] := 0;
      for k = 0 upto p-1:
        vp := V[k][ip];
        vq := V[k][iq];
        V[k][ip] := cc * vp - ss * vq;
        V[k][iq] := ss * vp + cc * vq;
      endfor;
    endfor;
    for i = 0 upto p-1:
      EIG[i] := R[i][i];
    endfor;

    % sort eigenvalues/eigenvectors in descending order
    for i = 0 upto p-2:
      for j = i+1 upto p-1:
        if EIG[j] > EIG[i]:
          tmp := EIG[i]; EIG[i] := EIG[j]; EIG[j] := tmp;
          for k = 0 upto p-1:
            tmpv := V[k][i]; V[k][i] := V[k][j]; V[k][j] := tmpv;
          endfor;
        fi;
      endfor;
    endfor;

    % deterministic sign: largest absolute component of each PC is positive
    for k = 0 upto p-1:
      ip := 0; maxv := 0;
      for j = 0 upto p-1:
        if abs(V[j][k]) > maxv:
          maxv := abs(V[j][k]);
          ip := j;
        fi;
      endfor;
      if V[ip][k] < 0:
        for j = 0 upto p-1:
          V[j][k] := -V[j][k];
        endfor;
      fi;
    endfor;

    % variable-PC correlations and PC scores
    for k = 0 upto p-1:
      if EIG[k] < 0: tmp := 0; else: tmp := EIG[k]; fi;
      s := sqrt(tmp);
      for j = 0 upto p-1:
        LOAD[j][k] := s * V[j][k];
      endfor;
    endfor;
    for i = 0 upto n-1:
      for k = 0 upto p-1:
        s := 0;
        for j = 0 upto p-1:
          s := s + Z[i][j] * V[j][k];
        endfor;
        SCORE[i][k] := s;
      endfor;
    endfor;
  endgroup
enddef;

% ---- color scale bar -------------------------------------------------------
def sp_colorbar(expr x, y, w, h, lo, hi, ndig) =
  begingroup
    save k, n, xa, xb, v;
    numeric k, n, xa, xb, v;
    n := 41;
    for k = 0 upto n-1:
      xa := x + k * w / n;
      xb := x + (k+1) * w / n;
      v := lo + k / (n-1) * (hi - lo);
      fill (xa, y) -- (xb, y) -- (xb, y+h) -- (xa, y+h) -- cycle
        withcolor spColor(v, lo, hi);
    endfor;
    draw (x, y) -- (x+w, y) -- (x+w, y+h) -- (x, y+h) -- cycle
      withpen pencircle scaled 0.5bp withcolor spAxisC;
    label.bot(textext(spFmt(lo, ndig)) scaled 0.65, (x, y - 0.08cm));
    label.bot(textext(spFmt(0.5*(lo+hi), ndig)) scaled 0.65,
              (x + 0.5*w, y - 0.08cm));
    label.bot(textext(spFmt(hi, ndig)) scaled 0.65, (x + w, y - 0.08cm));
  endgroup
enddef;

% ---- tiled heatmap ---------------------------------------------------------
% Matrix M[i][j]: row i from top, column j from left.  RL/CL are string
% arrays of row and column labels.
def sp_heatmap(expr rows, cols, cw, ch, lo, hi, ndig, ttl)(suffix M, RL, CL) =
  begingroup
    save i, j, x, y, v, W, H;
    numeric i, j, x, y, v, W, H;
    color c;
    W := cols * cw;
    H := rows * ch;
    for i = 0 upto rows-1:
      for j = 0 upto cols-1:
        x := j * cw;
        y := (rows - 1 - i) * ch;
        v := M[i][j];
        c := spColor(v, lo, hi);
        fill (x, y) -- (x+cw, y) -- (x+cw, y+ch) -- (x, y+ch) -- cycle
          withcolor c;
        draw (x, y) -- (x+cw, y) -- (x+cw, y+ch) -- (x, y+ch) -- cycle
          withpen pencircle scaled 0.45bp withcolor spLabelColor(c);
        label(textext(spFmt(v, ndig)) scaled 0.78,
              (x + 0.5*cw, y + 0.5*ch)) withcolor spLabelColor(c);
      endfor;
    endfor;
    draw (0, 0) -- (W, 0) -- (W, H) -- (0, H) -- cycle
      withpen pencircle scaled 1.0bp withcolor spAxisC;
    for j = 0 upto cols-1:
      label.top(textext(CL[j]) scaled 0.85,
                ((j + 0.5)*cw, H + 0.12cm));
    endfor;
    for i = 0 upto rows-1:
      label.lft(textext(RL[i]) scaled 0.85,
                (-0.14cm, (rows - 1 - i + 0.5)*ch));
    endfor;
    if length(ttl) > 0:
      label.top(textext(ttl) scaled 0.95, (0.5*W, H + 0.78cm));
    fi;
    sp_colorbar(0, -0.82cm, W, 0.28cm, lo, hi, ndig);
  endgroup
enddef;

% ---- correlation circle ----------------------------------------------------
def sp_correlation_circle(expr radius, p, pctOne, pctTwo)(suffix LOAD, NAMES) =
  begingroup
    save i, x, y, ang, px, py;
    numeric i, x, y, ang, px, py;
    color c;
    save ahlength, ahangle;
    ahlength := 5bp;
    ahangle := 30;
    % circle and inner 0.5 ring
    draw fullcircle scaled (2*radius)
      withpen pencircle scaled 0.9bp withcolor spAxisC;
    draw fullcircle scaled radius
      withpen pencircle scaled 0.4bp withcolor spGridC dashed evenly;
    draw (-radius, 0) -- (radius, 0)
      withpen pencircle scaled 0.5bp withcolor spGridC;
    draw (0, -radius) -- (0, radius)
      withpen pencircle scaled 0.5bp withcolor spGridC;
    label.bot(textext("$-1$") scaled 0.65, (-radius, -0.03cm));
    label.bot(textext("$1$") scaled 0.65, (radius, -0.03cm));
    label.lft(textext("$-1$") scaled 0.65, (-0.03cm, -radius));
    label.lft(textext("$1$") scaled 0.65, (-0.03cm, radius));
    label.top(textext("PC1 (" & spFmt(pctOne, 1) & "\%)") scaled 0.8,
              (radius + 0.25cm, 0));
    label.lft(textext("PC2 (" & spFmt(pctTwo, 1) & "\%)") rotated 90 scaled 0.8,
              (-radius - 0.25cm, 0));
    fill fullcircle scaled 2.5bp withcolor spAxisC;
    for i = 0 upto p-1:
      x := LOAD[i][0] * radius;
      y := LOAD[i][1] * radius;
      c := spPalette[i mod 8];
      drawarrow (0, 0) -- (x, y)
        withpen pencircle scaled 1.5bp withcolor c;
      if x*x + y*y > 0.0001:
        ang := angle((x, y));
        px := x + 0.22cm * cosd(ang);
        py := y + 0.22cm * sind(ang);
      else:
        px := 0.22cm;
        py := 0;
      fi;
      label(textext(NAMES[i]) scaled 0.95, (px, py)) withcolor c;
    endfor;
  endgroup
enddef;

endinput
