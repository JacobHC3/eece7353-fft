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

### 2026-11-30 (Catalina)

#### Changes
- cmult_w16, cmult_w64: products and sum are registered in the first stage, rounding and saturation in the second. Outputs and the 2-clock latency are unchanged.
- twiddle_rom_w64: stores the 0 to 45 degree values and builds the other angles by symmetry. All 64 outputs match the previous table.
- Removed tb/gen_twiddle_rom.v.
- Added tb/tb_fft64_reset.v, which resets mid-frame, checks that out_valid stays low, and checks 4 frames against DFT/64 after the reset.

#### Decisions
- Split the multipliers since their output registers were the worst paths in synthesis and P&R.
- Symmetric twiddle ROM to match the proposal block diagram.

### 2026-12-03 (Catalina), clock gating

#### Changes
- Added rtl/clk_gate.v, a latch and AND gate clock gate.
- reorder_buf: each row has its own gated clock, enabled only when that row is written.

#### Decisions
- Registers are 70% of the power, mostly clock power. Each reorder buffer row is written once per frame but was clocked every cycle.
- The OSU library has no clock gating cell, so the gate is built from a latch and an AND gate.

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
- Added the final synthesis reports and log to `syn/reports/` and the three Xcelium logs to `sim/`.

### 2026-11-28 (Jacob)

#### Changes
- `syn/genus.tcl`: added `set_db auto_ungroup none` so Genus keeps the 12 submodules of `fft64_top` instead of flattening them. In the flat netlist about 13k of 22.6k cells had generic names with no block owner.

#### Decisions
- Keep the RTL hierarchy through synthesis so Innovus can place each block inside its own placement guide and the area report gives a per-block breakdown.
- Cross-boundary optimization is lost which can impact timing results, reducing operational frequency.
- Catalina will rerun the full flow on a separate branch with her split multiplier RTL, using the same `genus.tcl` and `innovus.tcl`, so the report can compare the two results with only the RTL changed.

### 2026-12-02 (Catalina)

#### Changes
- Synthesized the split multiplier RTL with the same genus.tcl and fft64_top.sdc: timing met at 5 ns with +492 ps slack, 99,058 um^2 cell area, 24.0 mW with default activity.
- Zero delay and SDF gate-level simulations pass with 0 timing violations.
- Reports in syn/reports_cats/, logs in sim/xcelium_gate_*_cats.log.

### 2026-12-03 (Catalina), clock gating

#### Changes
- Re-synthesized with the clock gated reorder buffer: +446 ps slack, 85,127 um^2 cell area, 17.0 mW with default activity.
- Zero delay and SDF gate-level simulations pass with 0 timing violations.
- Reports in syn/reports_cg/, logs in sim/xcelium_gate_*_cg.log.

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

### 2026-11-28 (Jacob), pins and guides

#### Changes
- `pnr/innovus.tcl`: pins placed with `editPin` and fixed. `in_valid` and `in_data[15:0]` on the East edge, `out_valid`, `out_sof` and `out_data[15:0]` on the West edge, on metal3 at 2 um spacing, MSB at the top. `clk` on the North edge and `rst_n` on the South edge, on metal2.
- `pnr/innovus.tcl`: `setPlaceMode -placeIoPins false` so placement keeps the fixed pins.
- `pnr/innovus.tcl`: one soft placement guide per block (`createGuide`), sized from the hierarchical synthesis area report and arranged along the data flow. `u_deser`, `u_ser` and `u_ctrl` are left unguided.
- `pnr/innovus.tcl`: `write_sdf` now uses `-edges check_edge`. `tb/sdf_annotate_fft64_pnr.v` now reads `fft64_top_pnr.sdf`.

#### Decisions
- Use soft guides instead of fences, so the placer can move cells out of a guide if needed.


### 2026-11-28 (Jacob), GDSII and Calibre

#### Changes
- Added `pnr/freepdk45_stream.map`: GDS layer numbers that match the FreePDK45 Calibre deck. 
- Added `pnr/export_cells.sh` and `pnr/cells/gscl45nm_freepdk45.gds`: the 33 OSU cells streamed from their Virtuoso library with FreePDK45 layer numbers.
- Added `pnr/stream_gds.tcl`: rewrites the GDS from the routed checkpoint without rerunning PNR.
- `pnr/innovus.tcl`: `streamOut` uses the new map and cell GDS at 2000 units per um.
- Added `pnr/calibre/` with DRC and LVS rule wrappers, `run_drc.sh`, `run_lvs.sh`, and `make_cells_lvs.sh`.

#### Decisions
- The routed design was not changed. Only the GDS was rewritten, so the previous results stand.

### 2026-11-28 (Jacob), DRC fixes

#### Changes
- `syn/genus.tcl` and `pnr/innovus.tcl`: `NAND3X1` set to dont_use. Its layout fails Metal1.5 in DRC.
- `pnr/innovus.tcl`: `specifyCellPad BUFX2 -left 1 -right 1`, and power ring spacing raised from 1 um to 1.5 um.
- Earlier Calibre results moved to `pnr/calibre/drc_guided/` and `pnr/calibre/lvs_guided/`.

### 2026-12-02 (Catalina)

#### Changes
- pnr/mmmc.tcl: SDC path changed from ../syn/reports/ to ../syn/out/, since syn/reports/ was removed.

#### Results
- Setup and hold met at 200 MHz (+0.005 / +0.009 ns), no DRC violations, connectivity clean.
- 82,633 um^2 cell area, 65.2% density, 293,808 um wire length, 51.0 mW with default activity.
- Post-route SDF simulation passes with 0 timing violations. Calibre DRC 0 results, LVS CORRECT.
- Reports in pnr/reports_cats/, log in sim/xcelium_pnr_sdf_cats.log.

### 2026-12-03 (Catalina), clock gating

#### Results
- Setup and hold met at 200 MHz (+0.101 / +0.001 ns), no DRC violations.
- 74,396 um^2 cell area, 68.0% density, 270,832 um wire length, 43.8 mW with default activity.
- Post-route SDF simulation passes with 0 timing violations. Calibre DRC 0 results, LVS CORRECT.
- Reports in pnr/reports_cg/, log in sim/xcelium_pnr_sdf_cg.log.

## Repository

### 2026-11-30 (Jacob)

#### Changes
- `syn/netlist/`: replaced the flat netlist and SDF with the final hierarchical netlist (no `NAND3X1`) used for P&R.
- Removed reports, logs and Calibre results from earlier runs, the committed `sim/*.vcd` files, the empty `tb/tb_template.v`, and the empty `fpga/`, `references/`, `signoff/` and `vectors/` folders. Earlier runs are in commit `060367f`.
- `Makefile`: default `TB` is now `tb_fft64_top`; removed the unused `VEC_DIR`.
- Shortened `tb/results.md`, `syn/results.md` and `pnr/results.md` to final results plus a run history table.
