#!/bin/bash
# Builds the LVS copy of the OSU cell netlist: deck model names, and FAX1 PMOS widths
# corrected to the extracted layout (osu_soc/lib/source/netlists/FAX1.pex.netlist).
set -e
PDK_DIR=/ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45
sed -e "s/ pmos / PMOS_VTL /" -e "s/ nmos / NMOS_VTL /" $PDK_DIR/osu_soc/lib/files/cells.sp |
    awk '/^.subckt FAX1/{f=1} f&&/^M/{sub(/w=4.8u/,"w=1.2u"); sub(/w=3.6u/,"w=0.9u")} /^.ends FAX1/{f=0} {print}' > lvs/cells_lvs.sp
