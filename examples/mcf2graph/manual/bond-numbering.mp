% Bond numbering with arrows and edge annotations (from the mcf2graph manual)
input mcf2graph;
beginfigm
  #(60mm,18mm);
  sw_numbering:=Bond;
  ratio_chain_ring:=1;
  drawm("^15,-30,45,-45,60,$300,$0,1^$15'2^$345'3^$30'4^$345:?~dt,5'6=vf")
  ++(
    defaultscale:=0.5;
    labeloffset:=2bp;
    drawarrow B7/*.7{B7right}..{B1right}B1/*.7;   label.ulft("-30",B7/*.7);
    drawarrow B8/*.7{B8left}..{B2left}B2/*.7;     label.llft("45",B8/*.7);
    drawarrow B9/*.7{B9right}..{B3right}B3/*.7;   label.ulft("-45",B9/*.7);
    drawarrow B10/*.7{B10left}..{B4left}B4/*.7;   label.llft("60",B10/*.7);
  )
endfigm
bye
