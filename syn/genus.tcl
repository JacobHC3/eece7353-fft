set DESIGN  fft64_top
set RTL_DIR ../rtl
set LIB_DIR /ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45/osu_soc/lib/files

set_db init_lib_search_path $LIB_DIR
set_db init_hdl_search_path $RTL_DIR

read_libs gscl45nm.lib
# NAND3X1 layout fails FreePDK45 DRC rule Metal1.5
set_db [get_db lib_cells */NAND3X1] .dont_use true
read_hdl [glob $RTL_DIR/*.v]
elaborate $DESIGN
check_design -unresolved > out/check_design.rpt

read_sdc fft64_top.sdc
set_db auto_ungroup none

syn_generic
syn_map
syn_opt

report_qor    > out/qor.rpt
report_timing > out/timing.rpt
report_area   > out/area.rpt
report_gates  > out/gates.rpt
report_power  > out/power.rpt

write_hdl > out/fft64_top_netlist.v
write_sdc > out/fft64_top_syn.sdc
write_sdf -timescale ns -setuphold split -recrem split > out/fft64_top.sdf
exit
