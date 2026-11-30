# Changelog

## RTL

### 2026-10-21 (Jacob)

#### Decisions
- Core runs at 200 MHz with one complex sample every 2 cycles (100 MS/s)
  to keep the 16-bit serial pins from the proposal. Counter grows to 7 bits.
- Butterfly scaling is `(a +/- b + 1) >>> 1` per stage; output is FFT/64.
- Twiddle multiplier outputs saturate; the x(-j) rotation is folded into
  BF II add/subtract so no standalone negation exists.
- The 6-bit sample index travels down the pipeline with the data.

### 2026-11-11 (Jacob)

#### Changes
- Delay line, FFT control, input deserializer, output serializer, and the first + second butterfly module code added.
- Corresponding testbenches added for control, in deser, and delay line and their functionality was verified.
- Python FFT model code removed.

#### Decisions
- Twiddle factors to be generated outside of utilizing a Python model to keep everything in Verilog. Method TBD.

### 2026-11-12 (Jacob)

#### Changes
- Wrote the rest of the Verilog blocks awaiting full testbenches. 
- Developed Verilog based twiddle factor generation for the x64 twiddle factor multiplication, avoiding the use of a Python based FFT model for deriving the factor values.
- Added comprehensive testbenches for all remaining modules and a top level testbench for full functionality validation.
- Debugged several variable mismatches in previously committed code.

#### Decisions
- Analyze pipelining around multiply blocks to ensure timing constraints are met.

### 2026-11-14 (Jacob)

#### Changes
- Fixed variable mismatches between the in deserializer and the top module, also fixing their respective testbenches.

### 2026-11-19 (Jacob)

#### Changes
- Used Claude to revise testbenches, ensuring full test coverage of each functional block.
- Renamed the control counter signal from `cnt` to `count` in `in_deser`, `fft64_top` and `tb_in_deser` to match the `fft_ctrl` port.
- Added `tb/results.md` summarizing what each testbench result confirms including simulation waveforms and logs.
- `cmult_w64`: moved the pipeline register declarations above the twiddle ROM instance. The ROM address used `in_idx_r` before it was declared, which iverilog flagged as an implicit wire. Simulation still passed but synthesis might reject it or build a 1-bit wire which would break twiddle addressing.
- `bf1`, `bf2`: renamed `empty_lsbs` to `unused_lsbs`. The signal exists only to mark the LSBs dropped by the halving step as intentionally unused so Verilator lint failed on it.
- Removed functional testbench as it didnt provide meaningful results outside of the existing testbenches.
- `cmult_w16`, `cmult_w64`: moved the output register declarations and the clocked `always` block below the rounding and saturation logic so every signal is declared before it is used. Genus flagged these as used before declaration. 

## Synthesis

### 2026-11-19 (Jacob)

#### Changes
- Added `syn/genus.tcl` (Genus synthesis script) and `syn/fft64_top.sdc` (timing constraints).
- First synthesis of `fft64_top` with the OSU FreePDK45 `gscl45nm` library: timing met at 5 ns (200 MHz) with +93 ps slack and no violating paths.
- 26,870 cells (4,582 flip-flops), 99,773 um^2 cell area. Flip-flops are 36.6% of the area.
- Power reported as 23.5 mW using Genus default switching activity.


### 2026-11-22 (Jacob)

#### Changes
- RTL simulation of `tb_fft64_top` in Xcelium passes, matching the iverilog results.
- Zero delay gate-level simulation of the synthesized netlist passes with the same per-frame errors as RTL (Netlist Checkoff).
- First SDF gate-level simulation failed with 667 setup violations, mostly on the `u_tw64` and `u_tw16` multiplier output registers.
- `syn/genus.tcl`: `write_sdf` now uses `-setuphold split -recrem split`.
- `syn/fft64_top.sdc`: clock uncertainty raised from 0.1 ns to 0.4 ns.
- Added `tb/sdf_annotate_fft64.v`, which loads the SDF with `MAXIMUM` delays without changing `tb_fft64_top.v`.
- Re-synthesized: timing met at 5 ns with +38 ps slack after the 0.4 ns uncertainty (about 440 ps of real margin). Worst data path dropped from 4750 ps to 4505 ps. 26,910 cells, 99,840 um^2, 23.5 mW, all within 0.1% of the first run.
- SDF gate-level simulation of the new netlist passes: 99.96% of path delays and 100% of timing checks annotated, 0 timing violations, same per-frame errors as RTL.
- Added the final synthesis reports and log to `syn/reports/` and the three Xcelium logs to `sim/`.

### 2026-11-28 (Jacob)

#### Changes
- `syn/genus.tcl`: added `set_db auto_ungroup none` so Genus keeps the 12 submodules of `fft64_top` instead of flattening them. In the flat netlist about 13k of 22.6k cells had generic names with no block owner.

#### Decisions
- Keep the RTL hierarchy through synthesis so Innovus can place each block inside its own placement guide and the area report gives a per-block breakdown.
- Cross-boundary optimization is lost. If 200 MHz no longer meets timing with the hierarchy kept, review the critical path before continuing.
- Catalina will rerun the full flow on a separate branch with her split multiplier RTL, using the same `genus.tcl` and `innovus.tcl`, so the report can compare the two results with only the RTL changed.

#### Results
- Timing met at 5 ns with +11 ps slack (flat: +38 ps). 26,895 cells, 99,863 um^2, 23.3 mW, within 0.1% of the flat run. The netlist has 20 modules.
- Zero delay and SDF gate-level simulations pass with per-frame errors identical to the flat netlist. The SDF run has 0 timing violations.
- Added `syn/results.md` (flat and hierarchical gate-level results), reports in `syn/reports_hier/`, and `sim/xcelium_gate_func_hier.log` and `sim/xcelium_gate_sdf_hier.log`.

## Place and Route

### 2026-11-23 (Jacob)

#### Changes
- Added `pnr/innovus.tcl` and `pnr/mmmc.tcl`: floorplan at 70% utilization, power ring and metal6 stripes, `place_opt_design`, `clock_opt_design`, hold fix, routing, post-route optimization, fillers, reports, netlist, SDF, and GDSII output.
- Hold uncertainty overridden to 0.05 ns in P&R (the SDC 0.4 ns applies to both setup and hold) and on-chip variation analysis with CPPR enabled. Without it the hold fix raised density to 94%, routing left 16,507 DRC violations, and post-route optimization stopped with IMPOPT-6080.
- Added `tb/sdf_annotate_fft64_pnr.v` for the post-route SDF simulation.

#### Results
- Setup and hold met at 200 MHz (+0.006 ns each), no DRC violations, connectivity clean.
- 22,665 cells, 82,319 um^2 cell area, 65.0% density, die about 377 x 376 um, 49.9 mW with default activity.
- The default `write_sdf` output annotated only 78.85% of path delays and failed simulation. `-edges check_edge` annotates 100% and passes with 0 timing violations, matching RTL.
- Reports in `pnr/reports_flat/`, results in `pnr/results.md`, logs in `sim/xcelium_pnr_sdf_flat*.log`.

### 2026-11-28 (Jacob)

#### Changes
- `pnr/innovus.tcl`: pins placed with `editPin` and fixed. `in_valid` and `in_data[15:0]` on the East edge, `out_valid`, `out_sof` and `out_data[15:0]` on the West edge, on metal3 at 2 um spacing, MSB at the top. `clk` on the North edge and `rst_n` on the South edge, on metal2.
- `pnr/innovus.tcl`: `setPlaceMode -placeIoPins false` so placement keeps the fixed pins.
- `pnr/innovus.tcl`: one soft placement guide per block (`createGuide`), sized from the hierarchical synthesis area report and arranged along the data flow. `u_deser`, `u_ser` and `u_ctrl` are left unguided.
- `pnr/innovus.tcl`: `write_sdf` now uses `-edges check_edge`. `tb/sdf_annotate_fft64_pnr.v` now reads `fft64_top_pnr.sdf`.

#### Decisions
- Soft guides instead of fences, so the placer can move cells out of a guide if timing needs it.
- The pin sides match where the first run's placer put them, so wire length and timing should stay close to the 2026-11-23 run.

#### Results
- Setup +0.077 ns and hold +0.014 ns at 200 MHz, no DRC violations, connectivity clean. Setup slack improved by 71 ps over the 2026-11-23 run.
- 23,008 cells, 83,205 um^2 cell area (+1.1%), 65.5% density, die 378.3 x 375.8 um, 305,305 um of wire, 50.2 mW with default activity.
- All pins fixed in bit order, MSB at the top on both sides, at 2.09 um spacing (snapped to the metal3 track grid).
- Post-route SDF simulation passes from the script's own SDF: 100% annotated, 0 timing violations, identical to RTL.
- Reports in `pnr/reports/`, results in `pnr/results.md`, log in `sim/xcelium_pnr_sdf.log`.

### 2026-11-28 (Jacob), GDSII and Calibre

#### Changes
- Added `pnr/freepdk45_stream.map`: GDS layer numbers that match the FreePDK45 Calibre deck. The OSU `gds2_encounter.map` used other numbers and dropped via1.
- Added `pnr/export_cells.sh` and `pnr/cells/gscl45nm_freepdk45.gds`: the 33 OSU cells streamed from their Virtuoso library with FreePDK45 layer numbers. The OSU cell GDS files did not use them.
- Added `pnr/stream_gds.tcl`: rewrites the GDS from the routed checkpoint without rerunning P&R.
- `pnr/innovus.tcl`: `streamOut` uses the new map and cell GDS at 2000 units per um.
- Added `pnr/calibre/` with DRC and LVS rule wrappers, `run_drc.sh`, `run_lvs.sh`, and `make_cells_lvs.sh`.

#### Results
- Calibre DRC: 449 results on three wide-metal spacing rules. 407 are inside `NAND3X1` cells and 6 are at `BUFX2` abutments (library layout defects). 36 are from the power ring spacing in `innovus.tcl`.
- Calibre LVS: CORRECT after correcting `FAX1` PMOS widths in the LVS copy of `cells.sp`, which are 4 times too large compared to the extracted layout.

#### Decisions
- The routed design was not changed. Only the GDS was rewritten, so timing, power, and simulation results stand.

### 2026-11-28 (Jacob), DRC fixes

#### Changes
- `syn/genus.tcl` and `pnr/innovus.tcl`: `NAND3X1` set to dont_use. Its layout fails Metal1.5.
- `pnr/innovus.tcl`: `specifyCellPad BUFX2 -left 1 -right 1`, and power ring spacing raised from 1 um to 1.5 um.
- Earlier Calibre results moved to `pnr/calibre/drc_guided/` and `pnr/calibre/lvs_guided/`.

#### Results
- Synthesis: +32 ps slack, 26,962 cells, 100,004 um^2. Both gate-level simulations pass.
- P&R: setup +0.027 ns, hold +0.010 ns, 83,287 um^2, 65.5% density, 50.3 mW. Post-route SDF simulation passes with 0 timing violations.
- Calibre DRC 0 results, Calibre LVS CORRECT.
- Reports in `syn/reports_final/`, `pnr/reports_final/`, `pnr/calibre/drc/`, `pnr/calibre/lvs/`. Logs in `sim/xcelium_*_final.log`.
