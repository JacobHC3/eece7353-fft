#!/bin/bash
# Run from pnr/calibre after the Innovus run and stream_gds.tcl.
set -e
export PDK_DIR=/ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45
./make_cells_lvs.sh
cd lvs
v2lvs -v ../../out/fft64_top_pnr.v -o fft64_top.sp -lsp cells_lvs.sp -s cells_lvs.sp -s1 vdd -s0 gnd -log v2lvs.log
calibre -lvs -hier -turbo 4 -64 lvs.rul > lvs.out 2>&1
