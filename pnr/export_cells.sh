#!/bin/bash
# Streams the OSU FreePDK45 cell layouts out of Virtuoso with FreePDK45 layer numbers.
set -e
export PDK_DIR=/ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45
mkdir -p cells
cd cells
cat > cds.lib <<CDSLIB
DEFINE NCSU_TechLib_FreePDK45 $PDK_DIR/ncsu_basekit/lib/NCSU_TechLib_FreePDK45
DEFINE NCSU_Devices_FreePDK45 $PDK_DIR/ncsu_basekit/lib/NCSU_Devices_FreePDK45
DEFINE freepdk45_cells $PDK_DIR/osu_soc/lib/freepdk45_cells
CDSLIB
strmout -library freepdk45_cells -view layout -strmFile gscl45nm_freepdk45.gds -logFile strmout.log
