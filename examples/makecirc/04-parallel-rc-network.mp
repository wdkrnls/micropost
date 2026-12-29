% Circuit 4 (parallel-rc-network) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(4);
	source.a(origin,AC,90,"v","");
	resistor.a(S.a.n+(2cm,5mm),normal,90,"R_L","");
	inductor.a(R.a.l,Down,-90,"L","");
	resistor.b(R.a.l+(2cm,0),normal,90,"R_C","");
	capacitor.a(R.b.l,normal,-90,"C","");
	wireU(S.a.p,R.a.r,1cm,udsq);
	wireU(S.a.n,L.a.r,-1cm,udsq);
	wire((xpart R.a.r,ypart S.a.p + 1cm),R.b.r,rlsq);
	wire(C.a.r,(xpart L.a.r,ypart S.a.n-1cm),udsq);
endfig;
bye
