% Circuit 13 (rheostat-mesh) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(13);
	junction.a(origin,"")(bot);
	rheostat.a((5mm,2cm),Rrheo,0);
	junction.b(rh.a.s-(5mm,0),"")(top);
	resistor.a(rh.a.r+(2cm,0),normal,-90,"R_a","0,2\ohm");
	motor.a((xpart R.a.r,0),90,"E_c","");
	resistor.F(R.a.l+(2cm,0),variable,-90,"","");
	resistor.f((xpart R.F.l,0),normal,90,"","");
	wire(J.b,rh.a.s,nsq);
	wire(rh.a.r,R.a.l,nsq);
	wire(R.a.l,R.F.l,nsq);
	wire(R.F.r,R.f.r,nsq);
	wire(R.a.r,M.a.B,nsq);
	wire(J.a,R.f.l,nsq);
	ctext(J.a,J.b,"$V_a$",noarrow);
endfig;
bye
