% Circuit 15 (rectifier-filter) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(15);
	source.a(origin,AC,90,"v","");
	diode.a(S.a.p+(1cm,1cm),normal,0,pinA,"D_r","");
	capacitor.a(D.a.K+(5mm,-12mm),electrolytic,-90,"C_e","");
	impedance.a(D.a.K+(2cm,-1cm),-90,"Z_L","");
	wire(S.a.p,D.a.A,udsq);
	wire(D.a.K,Z.a.l,rlsq);
	wireU(S.a.n,Z.a.r,-1cm,udsq);
	wire(D.a.K+(5mm,0),C.a.l,nsq);
	wire(C.a.r,(xpart C.a.r,ypart S.a.n-1cm),nsq);
endfig;
bye
