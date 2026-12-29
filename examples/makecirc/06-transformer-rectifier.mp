% Circuit 6 (transformer-rectifier) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(6);
	transformer.a(origin,mid,0);
	diode.a(tf.a.ss+(1cm,1cm),normal,0,pinA,"D_1","");
	diode.b(tf.a.si+(1cm,-1cm),normal,0,pinA,"D_2","");
	impedance.a(D.a.K+(3cm,-4mm),-90,"Z_L","300\ohm");
	wire(tf.a.ss,D.a.A,udsq);
	wire(tf.a.si,D.b.A,udsq);
	wire(D.a.K,Z.a.l,rlsq);
	wire(Z.a.r,tf.a.m,udsq);
	wire(D.b.K,D.a.K+(1cm,0),rlsq);
	junction.a(D.a.K+(1cm,0),"")(top);
	centerto.A(tf.a.pi,tf.a.ps)(-25mm,sac);
	source.a(A,AC,90,"v","220 V");
	wire(S.a.p,tf.a.ps,udsq);
	wire(S.a.n,tf.a.pi,udsq);
	centreof.A((xpart S.a.p,ypart tf.a.ps),tf.a.ps,cur);
	current.a(c.A,phi.A,"i(t)","5 A");
	imesh(tf.a.ss+(2cm,0),3cm,1cm,cw,0,"I_{cc}");
endfig;
bye
