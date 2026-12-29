% Circuit 12 (two-mesh-voltages) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(12);
	junction.a(origin,"")(bot);
	junction.b((0,4cm),"")(top);
	ctext.lft(J.a,J.b,"$V_a=V_L=120\,\text{V}$",witharrow);
	current.L(J.b+(5mm,0),0,"I_L","");
	current.f(i.L.d+(5mm,-5mm),-90,"I_f","");
	current.a(i.L.d+(2cm,0),0,"I_a","");
	resistor.a(i.a.d+(15mm,-8mm),normal,-90,"R_a","0,25\ohm");
	motor.a(R.a.r,-90,"E_c","");
	resistor.f(i.f.d,normal,-90,"","");
	resistor.F(R.f.r,variable,-90,"","");
	puttext("$R_f$",R.f.r+(5mm,0));
	wire(J.b,R.a.l,rlsq);
	wire(J.a,M.a.B,rlsq);
	wire(i.f.s+(0,5mm),R.f.l,nsq);
	wire(R.F.r,(xpart R.F.r,0),nsq);
endfig;
bye
