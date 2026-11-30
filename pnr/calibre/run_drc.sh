#!/bin/bash
# Run from pnr/calibre after stream_gds.tcl.
set -e
export PDK_DIR=/ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45
cd drc
calibre -drc -hier -turbo 4 -64 drc.rul > drc.out 2>&1
