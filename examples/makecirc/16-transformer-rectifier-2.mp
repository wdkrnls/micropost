% Circuit 16 (transformer-rectifier-2) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(16);
	transformer.a(origin,mid,0);
	diode.a(tf.a.ss+(1cm,1cm),normal,0,pinA,"D_1","");
	diode.b(tf.a.si+(1cm,-1cm),normal,0,pinA,"D_2","");
	capacitor.a(D.a.K+(3cm,-6mm),electrolytic,-90,"C_e","");
	impedance.a(D.a.K+(5cm,-4mm),-90,"Z_L","");
	wire(tf.a.ss,D.a.A,udsq);
	wire(tf.a.si,D.b.A,udsq);
	wire(D.a.K,Z.a.l,rlsq);
	wire(Z.a.r,tf.a.m,udsq);
	wire(D.b.K,D.a.K+(1cm,0),rlsq);
	junction.a(D.a.K+(1cm,0),"")(top);
	centerto.A(tf.a.pi,tf.a.ps)(-25mm,sac);
	source.a(A,AC,90,"v","");
	wire(S.a.p,tf.a.ps,udsq);
	wire(S.a.n,tf.a.pi,udsq);
	wire(D.a.K+(3cm,0),C.a.l,nsq);
	wire(C.a.r,(xpart C.a.r,ypart tf.a.m),nsq);
endfig;
bye
