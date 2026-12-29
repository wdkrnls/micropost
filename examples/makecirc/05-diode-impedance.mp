% Circuit 5 (diode-impedance) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(5);
	source.a(origin,AC,90,"v","");
	diode.a(S.a.p+(1cm,1cm),normal,0,pinA,"D_r","");
	impedance.a(D.a.K+(1cm,-1cm),-90,"Z_L","");
	wire(S.a.p,D.a.A,udsq);
	wire(D.a.K,Z.a.l,rlsq);
	wireU(S.a.n,Z.a.r,-1cm,udsq);
endfig;
bye
