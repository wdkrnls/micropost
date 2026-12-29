% Circuit 10 (generator-circuit) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(10);
	generator.a(origin,90,"E_g","");
	resistor.a(G.a.B,normal,90,"R_a","");
	resistor.f(G.a.D-(2cm,0),normal,90,"","");
	resistor.F(R.f.r,variable,90,"","");
	resistor.L(G.a.B+(2cm,-5mm),normal,90,"R_L","");
	current.a(R.a.r,90,"I_a","");
	wireU(i.a.d,R.L.r,5mm,udsq);
	wireU(G.a.D,R.L.l,-5mm,udsq);
	wire(i.a.d+(0,5mm),R.F.r,rlsq);
	wire(R.f.l,G.a.D-(0,5mm),udsq);
	ctext(R.f.l-(5mm,0),R.F.r-(5mm,0),"$R_f$",noarrow);
	current.f(i.a.d+(-1cm,5mm),180,"","$I_f$");
	current.L(i.a.d+(1cm,5mm),0,"I_L","");
	ctext.lft(R.f.l-(1cm,5mm),(xpart R.F.r-1cm,ypart i.a.d+5mm),"$V_f$",witharrow);
	ctext.rt((xpart R.L.l+1cm,-5mm),(xpart R.L.r+1cm,ypart i.a.d+5mm),"$V_L$",witharrow);
endfig;
bye
