% MicroPost showcase: mcf2graph geometry with MicroTeX prose+math labels.
input mcf2graph;
fsize := (56mm, 34mm);
fmargin := (2mm, 2mm);
max_blength := 4mm;
sw_frame := Outside;

beginfigm
  drawm("^30,Ph")
  **(
    label.bot(textext("Benzene $C_6H_6$") scaled 0.55,
              (0.5*xpart fsize, ypart fsize - 1mm));
    label.top(textext("drawn with mcf2graph, typeset with MicroTeX") scaled 0.45,
              (0.5*xpart fsize, 1.5mm));
    label.lft(textext("aromatic ring") scaled 0.5,
              (xpart fsize - 1mm, 0.5*ypart fsize));
  )
endfigm
bye
