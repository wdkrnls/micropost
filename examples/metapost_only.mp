% Pure MetaPost: geometry only, no TeX typesetting at all.
prologues := 0;

beginfig(1);
  u := 1cm;
  color ink, accent, soft;
  ink := (0.12, 0.16, 0.24);
  accent := (0.85, 0.28, 0.22);
  soft := (0.80, 0.88, 1.00);

  % a soft disc and a ring
  fill fullcircle scaled 4u withcolor soft;
  draw fullcircle scaled 4u withpen pencircle scaled 1.4bp withcolor ink;
  draw fullcircle scaled 2.6u withpen pencircle scaled 0.8bp withcolor ink;

  % a five-pointed star made from a regular polygon
  pair P[];
  for i = 0 upto 4:
    P[i] := 1.1u * dir(90 + 72*i);
  endfor
  draw P0--P2--P4--P1--P3--cycle withpen pencircle scaled 1.2bp withcolor ink;
  fill P0--P2--P4--P1--P3--cycle withcolor (1, 0.92, 0.72);

  % a red dot and a curved arrow
  fill fullcircle scaled 0.36u shifted (1.25u, -1.25u) withcolor accent;
  draw (1.25u, -1.25u){dir(140)}..{dir(60)}(-1.25u, 1.25u)
       withpen pencircle scaled 1.1bp withcolor accent;
endfig;
end;
