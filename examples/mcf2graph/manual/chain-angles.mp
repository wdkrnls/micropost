% Chain angles with edge annotations (from the mcf2graph manual)
input mcf2graph;
beginfigm
  #(60mm,20mm);
  sw_numbering:=Bond;
  ratio_chain_ring:=1;
  drawm("^-30,!6,1^-120'2^60'3^-60'4^60'5^-60'6^60:?~dt")
  ++(
    defaultscale:=0.5;
    labeloffset:=2bp;
    drawarrow B7/*.7{B7right}..{B1right}B1/*.7;   label.ulft("-60",B7/*.7);
    drawarrow B8/*.7{B8left}..{B2left}B2/*.7;     label.llft("60",B8/*.7);
    drawarrow B9/*.7{B7right}..{B3right}B3/*.7;   label.ulft("-60",B9/*.7);
    drawarrow B10/*.7{B7left}..{B4left}B4/*.7;    label.llft("60",B10/*.7);
  )
endfigm
bye
