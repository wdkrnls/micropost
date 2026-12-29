% Circuit 3 (rlc-circuit) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(3);
	source.a(origin,AC,90,"v","220 V");
	resistor.a(S.a.p+(2cm,1cm),normal,0,"R","15\ohm");
	inductor.a(R.a.r+(2cm,-10mm),Up,-90,"L","5 H");
	centerto.A(R.a.l,R.a.r)(-3.2cm,cap);
	capacitor.a(A,normal,0,"C","12 pF");
	wire(S.a.p,R.a.l,udsq);
	wire(R.a.r,L.a.l,rlsq);
	wire(S.a.n,C.a.l,udsq);
	wire(C.a.r,L.a.r,rlsq);
endfig;
bye
