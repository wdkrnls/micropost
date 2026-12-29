% Circuit 1 (rc-circuit) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(1);
	source.a(origin, AC, 90,"v","220 V");
	resistor.a(S.a.p+(2cm,1cm),normal,0,"R","5\ohm");
	centreof.A(R.a.r+(2cm,0),(xpart R.a.r + 2cm,ypart S.a.n - 1cm),cap);
	capacitor.a(c.A,normal,phi.A,"C","");
	wire(S.a.p,R.a.l,udsq);
	wire(R.a.r,C.a.l,rlsq);
	wireU(S.a.n,C.a.r,-1cm,udsq);
	imesh(S.a.n+(3cm,5mm),25mm,15mm,cw,0,"i(t)");
endfig;
bye
