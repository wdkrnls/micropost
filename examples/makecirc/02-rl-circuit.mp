% Circuit 2 (rl-circuit) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(2);
	source.a(origin, AC, 90,"v","220 V");
	resistor.a(S.a.p+(2cm,1cm),normal,0,"R","15\ohm");
	inductor.a(R.a.r+(2cm,-10mm),Up,-90,"L","");
	wire(S.a.p,R.a.l,udsq);
	wire(R.a.r,L.a.l,rlsq);
	wireU(S.a.n,L.a.r,-1cm,udsq);
endfig;
bye
