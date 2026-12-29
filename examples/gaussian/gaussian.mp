% gaussian.mp -- 100 points from a bivariate normal distribution and plot macros
%
% Deterministic dataset: mean (0,0), both standard deviations 1, correlation 0.5.
% Generation: Box-Muller for standard normal pairs, then the usual linear
% correlation transform.  The same points and 12 bins are shared by all three
% figure macros:
%
%   draw_gaussian_scatter    bare scatterplot
%   draw_gaussian_marginals  two marginal histograms (x and y)
%   draw_gaussian_joint      scatterplot with x marginal on top and y on the right
%
% Usage: input gaussian; beginfig(1); draw_gaussian_scatter; endfig; bye

if known gaussianplotsloaded: endinput fi;
numeric gaussianplotsloaded;
gaussianplotsloaded := 1;

numeric gN;      gN := 100;
numeric gRho;    gRho := 0.5;     % correlation coefficient
numeric gSeed;   gSeed := 1234;   % fixed for reproducible figures
numeric gBins;   gBins := 12;
numeric gR;                        % symmetric axis half-range, set from data
numeric gBinW;
numeric gMaxCnt;
numeric gX[], gY[];                % point coordinates
numeric gCntX[], gCntY[];          % histogram counts

% ---- data ------------------------------------------------------------------
numeric gua, gub, grr, gth, gzp, gzq, gm, gax, gay, gbx, gby;
randomseed := gSeed;
for i := 1 step 2 until gN:
  gua := 1 - uniformdeviate 1;     % (0,1]
  if gua <= 0: gua := 0.000001; fi
  gub := uniformdeviate 1;
  grr := sqrt(-2 * (mlog(gua) / 256));   % mlog(x)/256 is ln(x)
  gth := 360 * gub;
  gzp := grr * cosd(gth);
  gzq := grr * sind(gth);
  gX[i] := gzp;
  gY[i] := gRho * gzp + sqrt(1 - gRho*gRho) * gzq;
  if i+1 <= gN:
    gX[i+1] := gzq;
    gY[i+1] := gRho * gzq + sqrt(1 - gRho*gRho) * gzp;
  fi
endfor

gm := 0;
for i := 1 upto gN:
  gax := abs(gX[i]); if gax > gm: gm := gax; fi
  gay := abs(gY[i]); if gay > gm: gm := gay; fi
endfor
% round the half-range to half-integers so tick marks stay inside the frame
gR := 0.5 * ceiling(2*gm + 0.4);

% ---- histograms on the same bins over [-gR, gR] ----------------------------
gBinW := 2*gR / gBins;
for k := 0 upto gBins-1:
  gCntX[k] := 0;
  gCntY[k] := 0;
endfor
for i := 1 upto gN:
  gbx := floor((gX[i] + gR) / gBinW);
  if gbx < 0: gbx := 0; elseif gbx >= gBins: gbx := gBins-1; fi
  gCntX[gbx] := gCntX[gbx] + 1;
  gby := floor((gY[i] + gR) / gBinW);
  if gby < 0: gby := 0; elseif gby >= gBins: gby := gBins-1; fi
  gCntY[gby] := gCntY[gby] + 1;
endfor
gMaxCnt := 1;
for k := 0 upto gBins-1:
  if gCntX[k] > gMaxCnt: gMaxCnt := gCntX[k]; fi
  if gCntY[k] > gMaxCnt: gMaxCnt := gCntY[k]; fi
endfor

% ---- style -----------------------------------------------------------------
color gPointC, gBarFill, gBarLine, gGridC, gAxisC;
gPointC  := (0.12, 0.35, 0.78);
gBarFill := (0.72, 0.82, 0.96);
gBarLine := (0.20, 0.35, 0.62);
gGridC   := (0.88, 0.88, 0.88);
gAxisC   := (0.25, 0.25, 0.25);

% map data coordinates to a square plotting area at (ox, oy), side `side`
vardef gMap(expr ox, oy, side, x, y) =
  (ox + (x + gR)/(2*gR)*side, oy + (y + gR)/(2*gR)*side)
enddef;

% ---- scatter plot frame/axes -----------------------------------------------
def gScatterFrame(expr ox, oy, side, showticks) =
  begingroup
    save t, p, lo, hi;
    numeric t, p, lo, hi;
    lo := -floor(gR);
    hi := floor(gR);
    for t := lo upto hi:
      p := ox + (t + gR)/(2*gR)*side;
      draw (p, oy)--(p, oy+side) withpen pencircle scaled 0.3bp withcolor gGridC;
    endfor
    for t := lo upto hi:
      p := oy + (t + gR)/(2*gR)*side;
      draw (ox, p)--(ox+side, p) withpen pencircle scaled 0.3bp withcolor gGridC;
    endfor
    draw (ox, oy)--(ox+side, oy)--(ox+side, oy+side)--(ox, oy+side)--cycle
      withpen pencircle scaled 0.6bp withcolor gAxisC;
    if showticks > 0:
      for t := lo upto hi:
        p := ox + (t + gR)/(2*gR)*side;
        draw (p, oy)--(p, oy-3bp) withpen pencircle scaled 0.5bp withcolor gAxisC;
        label.bot(textext(decimal(t)) scaled 0.75, (p, oy-6bp));
        p := oy + (t + gR)/(2*gR)*side;
        draw (ox, p)--(ox-3bp, p) withpen pencircle scaled 0.5bp withcolor gAxisC;
        label.lft(textext(decimal(t)) scaled 0.75, (ox-6bp, p));
      endfor
      label.bot(textext("$x$"), (ox+0.5*side, oy-1.1cm));
      label.lft(textext("$y$") rotated 90, (ox-1.05cm, oy+0.5*side));
    fi
  endgroup
enddef;

def gScatterPoints(expr ox, oy, side) =
  begingroup
    save i, p;
    numeric i;
    pair p;
    for i := 1 upto gN:
      p := gMap(ox, oy, side, gX[i], gY[i]);
      fill fullcircle scaled 3.0bp shifted p withcolor gPointC;
    endfor
  endgroup
enddef;

% ---- vertical histogram over the bins of x (which=0) or y (which=1) ----------
def gHistogram(expr ox, oy, width, height, which, showticks) =
  begingroup
    save k, xa, xb, cnt, bh, t, p, c, cstep, lo, hi;
    numeric k, xa, xb, cnt, bh, t, p, c, cstep, lo, hi;
    for k := 0 upto gBins-1:
      xa := ox + k*width/gBins;
      xb := ox + (k+1)*width/gBins;
      if which = 0: cnt := gCntX[k]; else: cnt := gCntY[k]; fi
      bh := cnt / gMaxCnt * height;
      if bh > 0:
        fill (xa, oy)--(xb, oy)--(xb, oy+bh)--(xa, oy+bh)--cycle
          withcolor gBarFill;
        draw (xa, oy)--(xb, oy)--(xb, oy+bh)--(xa, oy+bh)--cycle
          withpen pencircle scaled 0.4bp withcolor gBarLine;
      fi
    endfor
    draw (ox, oy)--(ox+width, oy) withpen pencircle scaled 0.6bp withcolor gAxisC;
    draw (ox, oy)--(ox, oy+height) withpen pencircle scaled 0.6bp withcolor gAxisC;
    if showticks > 0:
      lo := -floor(gR);
      hi := floor(gR);
      for t := lo upto hi:
        p := ox + (t + gR)/(2*gR)*width;
        draw (p, oy)--(p, oy-3bp) withpen pencircle scaled 0.5bp withcolor gAxisC;
        label.bot(textext(decimal(t)) scaled 0.75, (p, oy-6bp));
      endfor
      if gMaxCnt >= 20: cstep := 10;
      elseif gMaxCnt >= 10: cstep := 5;
      else: cstep := 2; fi
      for c := 0 upto gMaxCnt:
        if (c mod cstep) = 0:
          p := oy + c/gMaxCnt*height;
          draw (ox, p)--(ox-3bp, p) withpen pencircle scaled 0.5bp withcolor gAxisC;
          label.lft(textext(decimal(c)) scaled 0.7, (ox-6bp, p));
        fi
      endfor
      if which = 0:
        label.bot(textext("$x$"), (ox+0.5*width, oy-1.05cm));
      else:
        label.bot(textext("$y$"), (ox+0.5*width, oy-1.05cm));
      fi
      label.lft(textext("count") rotated 90, (ox-1.25cm, oy+0.5*height));
    fi
  endgroup
enddef;

% ---- horizontal histogram for the y marginal on the right of the scatter ----
def gHistogramRight(expr ox, oy, width, height) =
  begingroup
    save k, ya, yb, cnt, bw;
    numeric k, ya, yb, cnt, bw;
    for k := 0 upto gBins-1:
      ya := oy + k*height/gBins;
      yb := oy + (k+1)*height/gBins;
      cnt := gCntY[k];
      bw := cnt / gMaxCnt * width;
      if bw > 0:
        fill (ox, ya)--(ox+bw, ya)--(ox+bw, yb)--(ox, yb)--cycle
          withcolor gBarFill;
        draw (ox, ya)--(ox+bw, ya)--(ox+bw, yb)--(ox, yb)--cycle
          withpen pencircle scaled 0.4bp withcolor gBarLine;
      fi
    endfor
    draw (ox, oy)--(ox, oy+height) withpen pencircle scaled 0.6bp withcolor gAxisC;
    draw (ox, oy)--(ox+width, oy) withpen pencircle scaled 0.6bp withcolor gAxisC;
  endgroup
enddef;

% ---- the three public figures ----------------------------------------------
def draw_gaussian_scatter =
  begingroup
    save side;
    numeric side;
    side := 8cm;
    gScatterFrame(0, 0, side, 1);
    gScatterPoints(0, 0, side);
    label.top(textext("100 points from a bivariate normal distribution") scaled 0.85,
              (0.5*side, side + 0.18cm));
  endgroup
enddef;

def draw_gaussian_marginals =
  begingroup
    save pw, ph, gap;
    numeric pw, ph, gap;
    pw := 6cm;
    ph := 4cm;
    gap := 1.5cm;
    gHistogram(0, 0, pw, ph, 0, 1);
    gHistogram(pw + gap, 0, pw, ph, 1, 1);
    label.top(textext("$x$ marginal histogram") scaled 0.8, (0.5*pw, ph + 0.18cm));
    label.top(textext("$y$ marginal histogram") scaled 0.8,
              (pw + gap + 0.5*pw, ph + 0.18cm));
    label.top(textext("Marginal histograms of the same 100 points ($12$ bins)") scaled 0.85,
              (pw + 0.5*gap, ph + 0.95cm));
  endgroup
enddef;

def draw_gaussian_joint =
  begingroup
    save side, gap, hh, wh;
    numeric side, gap, hh, wh;
    side := 7cm;
    gap := 0.22cm;
    hh := 0.3*side;
    wh := 0.3*side;
    gScatterFrame(0, 0, side, 1);
    gScatterPoints(0, 0, side);
    gHistogram(0, side + gap, side, hh, 0, 0);
    gHistogramRight(side + gap, 0, wh, side);
    label.top(textext("$x$ marginal") scaled 0.7,
              (0.5*side, side + gap + hh + 0.12cm));
    label.top(textext("$y$ marginal") scaled 0.7,
              (side + gap + 0.5*wh, side + 0.22cm));
    label.top(textext("Scatterplot with marginal histograms") scaled 0.85,
              (0.5*(side + gap + wh), side + gap + hh + 0.8cm));
  endgroup
enddef;

endinput
