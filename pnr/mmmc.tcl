set OSU_LIB /ECEnet/Apps1/linux/cad12/tools/PDKs/FreePDK45/osu_soc/lib/files

create_library_set -name typ_libs -timing [list $OSU_LIB/gscl45nm.lib]
create_rc_corner -name typ_rc -T 27
create_delay_corner -name typ_corner -library_set typ_libs -rc_corner typ_rc
create_constraint_mode -name func -sdc_files [list ../syn/reports/fft64_top_syn.sdc]
create_analysis_view -name typ_view -constraint_mode func -delay_corner typ_corner
set_analysis_view -setup [list typ_view] -hold [list typ_view]
