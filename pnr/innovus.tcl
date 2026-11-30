set DESIGN  fft64_top
set OSU_DIR /ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45/osu_soc
set OSU_LIB $OSU_DIR/lib/files

setMultiCpuUsage -localCpu 4

# Import
set init_verilog   ../syn/netlist/${DESIGN}_netlist.v
set init_top_cell  $DESIGN
set init_lef_file  $OSU_LIB/gscl45nm.lef
set init_mmmc_file mmmc.tcl
set init_pwr_net   vdd
set init_gnd_net   gnd
init_design

globalNetConnect vdd -type pgpin -pin vdd -inst * -override
globalNetConnect gnd -type pgpin -pin gnd -inst * -override
globalNetConnect vdd -type tiehi
globalNetConnect gnd -type tielo

set_interactive_constraint_modes [all_constraint_modes -active]
set_clock_uncertainty -hold 0.05 [get_clocks clk]
set_interactive_constraint_modes {}
setAnalysisMode -analysisType onChipVariation -cppr both

# Floorplan: square core, 70% utilization, 10 um core-to-edge margin
floorPlan -site CoreSite -r 1.0 0.7 10 10 10 10

# Pins: inputs East next to u_deser, outputs West next to u_ser, buses MSB at the top
setPinAssignMode -pinEditInBatch true
set in_pins  [list in_valid]
for {set bit 15} {$bit >= 0} {incr bit -1} { lappend in_pins "in_data\[$bit\]" }
set out_pins [list out_valid out_sof]
for {set bit 15} {$bit >= 0} {incr bit -1} { lappend out_pins "out_data\[$bit\]" }
editPin -side Right  -layer metal3 -spreadType CENTER -spreadDirection clockwise        -spacing 2.0 -unit MICRON -fixedPin 1 -pin $in_pins
editPin -side Left   -layer metal3 -spreadType CENTER -spreadDirection counterclockwise -spacing 2.0 -unit MICRON -fixedPin 1 -pin $out_pins
editPin -side Top    -layer metal2 -spreadType CENTER -fixedPin 1 -pin clk
editPin -side Bottom -layer metal2 -spreadType CENTER -fixedPin 1 -pin rst_n
setPinAssignMode -pinEditInBatch false

# Power Layout: ring around the core, vertical stripes, and row connections
addRing -nets {vdd gnd} -type core_rings -follow core \
    -layer {top metal5 bottom metal5 left metal6 right metal6} \
    -width {top 2 bottom 2 left 2 right 2} \
    -spacing {top 1.5 bottom 1.5 left 1.5 right 1.5} \
    -offset {top 1 bottom 1 left 1 right 1}
addStripe -nets {vdd gnd} -layer metal6 -direction vertical \
    -width 1 -spacing 1 -set_to_set_distance 50 -start_from left -start_offset 25
sroute -connect {corePin} -nets {vdd gnd}

# Placement guides: one soft guide per block, sized from the synthesis area report
# and arranged along the data flow. Boxes are fractions of the core: llx lly urx ury.
# u_deser, u_ser and u_ctrl are left unguided so they settle next to their pins.
lassign [lindex [dbGet top.fPlan.coreBox] 0] core_llx core_lly core_urx core_ury
set core_w [expr {$core_urx - $core_llx}]
set core_h [expr {$core_ury - $core_lly}]
set block_guides {
    u_reorder {0.00 0.45  0.72 1.00}
    u_st1     {0.72 0.45  1.00 1.00}
    u_st2     {0.80 0.00  1.00 0.45}
    u_tw64    {0.51 0.00  0.80 0.45}
    u_st3     {0.40 0.00  0.51 0.45}
    u_st4     {0.31 0.00  0.40 0.45}
    u_tw16    {0.11 0.00  0.31 0.45}
    u_st5     {0.00 0.00  0.11 0.225}
    u_st6     {0.00 0.225 0.11 0.45}
}
foreach {inst box} $block_guides {
    lassign $box fx0 fy0 fx1 fy1
    createGuide $inst [expr {$core_llx + $fx0 * $core_w}] [expr {$core_lly + $fy0 * $core_h}] \
                      [expr {$core_llx + $fx1 * $core_w}] [expr {$core_lly + $fy1 * $core_h}]
}

# Placement
setDesignMode -process 45
setPlaceMode -placeIoPins false
# BUFX2 edge metal1 fails Metal1.5 when abutted; NAND3X1 fails it inside the cell
specifyCellPad BUFX2 -left 1 -right 1
setDontUse NAND3X1 true
place_opt_design
saveDesign out/${DESIGN}_placed.enc

# Clock tree
set_ccopt_property buffer_cells   {CLKBUF1 CLKBUF2 CLKBUF3}
set_ccopt_property inverter_cells {INVX1 INVX2 INVX4 INVX8}
create_ccopt_clock_tree_spec
clock_opt_design
optDesign -postCTS -hold
saveDesign out/${DESIGN}_cts.enc

# Routing
setNanoRouteMode -routeWithTimingDriven true
routeDesign
setExtractRCMode -engine postRoute
optDesign -postRoute
optDesign -postRoute -hold
addFiller -cell FILL -prefix FILL
saveDesign out/${DESIGN}_routed.enc

# Reports
verify_drc -report out/verify_drc.rpt
verifyConnectivity -type all -report out/verify_connectivity.rpt
timeDesign -postRoute -outDir out/timing_setup
timeDesign -postRoute -hold -outDir out/timing_hold
report_timing > out/timing.rpt
summaryReport -noHtml -outfile out/summary.rpt
reportGateCount -outfile out/gates.rpt
report_power -outfile out/power.rpt

# Outputs 
if {[catch {saveNetlist out/${DESIGN}_pnr.v} msg]} { puts "OUTPUT FAILED: saveNetlist: $msg" }
if {[catch {saveNetlist -includePowerGround out/${DESIGN}_pnr_pg.v} msg]} { puts "OUTPUT FAILED: saveNetlist pg: $msg" }
if {[catch {write_sdf -edges check_edge -setuphold split -recrem split out/${DESIGN}_pnr.sdf} msg]} {
    puts "OUTPUT FAILED: write_sdf with split options: $msg"
    catch {write_sdf out/${DESIGN}_pnr.sdf}
}
if {[catch {streamOut out/${DESIGN}.gds -mapFile freepdk45_stream.map \
        -merge cells/gscl45nm_freepdk45.gds -units 2000 -mode ALL} msg]} {
    puts "OUTPUT FAILED: streamOut: $msg"
}

exit
