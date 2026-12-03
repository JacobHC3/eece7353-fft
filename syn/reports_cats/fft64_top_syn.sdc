# ####################################################################

#  Created by Genus(TM) Synthesis Solution 26.10-p002_1 on Mon Nov 30 21:01:48 EST 2026

# ####################################################################

set sdc_version 2.0

set_units -capacitance 1000fF
set_units -time 1000ps

# Set the current design
current_design fft64_top

create_clock -name "clk" -period 5.0 -waveform {0.0 2.5} [get_ports clk]
set_clock_gating_check -setup 0.0 
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports rst_n]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports in_valid]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[15]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[14]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[13]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[12]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[11]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[10]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[9]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[8]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[7]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[6]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[5]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[4]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[3]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[2]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[1]}]
set_input_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {in_data[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports out_valid]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[15]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[14]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[13]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[12]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[11]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[10]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[9]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[8]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[7]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[6]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[5]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[4]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[3]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[2]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[1]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports {out_data[0]}]
set_output_delay -clock [get_clocks clk] -add_delay 0.5 [get_ports out_sof]
set_wire_load_mode "enclosed"
set_dont_use [get_lib_cells gscl45nm/NAND3X1] true
set_clock_uncertainty -setup 0.4 [get_clocks clk]
set_clock_uncertainty -hold 0.4 [get_clocks clk]
