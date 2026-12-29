% Circuit 9 (rheostat-transformer-meters) from makecirc's ejemplos.mp
input makecirc;
initlatex("\usepackage{amsmath,amssymb}");
beginfig(9);
	rheostat.a(origin,Lrheo,0);
	wire(rh.a.s,rh.a.s+(-1cm,0),udsq);
	wire(rh.a.i,(-1cm,0),nsq);
	transformer.a((5cm,0),normal,0);
	meains.a(tf.a.ps-(1cm,0),ampere,180,"");
	meains.b((xpart rh.a.r + 5mm,ypart tf.a.ps),watt,0,"");
	centerto.A(tf.a.pi,tf.a.ps,-1cm,ins);
	centerto.B(mi.a.r,mi.b.r,0,0);
	meains.c((xpart B,ypart A),volt,90,"");
	wire(rh.a.i,tf.a.pi,nsq);
	wire(rh.a.r,mi.b.l,udsq);
	wire(mi.b.r,mi.a.r,nsq);
	wire(B,mi.c.r,nsq);
	wire(mi.c.l,(xpart B,0),nsq);
	wire(mi.b.p,(xpart mi.b.p,0),nsq);
	wire(mi.a.l,tf.a.ps,nsq);
	wireU(tf.a.si,tf.a.ss,1cm,rlsq);
	current(mi.b.l-(2mm,0),0,"I_1","");
endfig;
bye
