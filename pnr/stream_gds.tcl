set DESIGN fft64_top

restoreDesign out/${DESIGN}_routed.enc.dat $DESIGN
streamOut out/${DESIGN}.gds -mapFile freepdk45_stream.map \
    -merge cells/gscl45nm_freepdk45.gds -units 2000 -mode ALL

exit
