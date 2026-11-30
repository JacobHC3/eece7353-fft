# Place and Route Results

Innovus 26.10 runs of `pnr/innovus.tcl` on the Genus netlist, with post-route gate-level simulation in Xcelium 26.03 using `tb_fft64_top`. Synthesis results are in `syn/results.md`.

## Flat netlist, auto-placed pins (2026-11-23)

Reports are in `pnr/reports_flat/`. Logs are in `sim/`.

| Metric | Result |
|---|---|
| Setup WNS / TNS at 5 ns | +0.006 ns / 0, 0 violating paths |
| Hold WNS / TNS | +0.006 ns / 0, 0 violating paths |
| `verify_drc` | No DRC violations |
| `verifyConnectivity` | No problems or warnings |
| Cells / gate equivalents | 22,665 / 29,234 |
| Cell area (no fillers) | 82,319 um^2 |
| Core / chip area | 126,981 / 141,741 um^2 (die about 377 x 376 um) |
| Density | 65.0% (96.4% with fillers) |
| Total wire length | 303,730 um |
| Power, default activity | 49.9 mW (63.7% internal, 35.3% switching, 1.0% leakage) |

The 5,540 `max_cap` entries in the setup summary come from library outputs with `max_capacitance : 0`, not real overloads. `max_tran`, `max_fanout`, and `max_length` are all 0.

### Post-route SDF simulation

The SDF from `write_sdf` was simulated with `tb/sdf_annotate_fft64_pnr.v` (`MAXIMUM` delays). The default SDF does not annotate correctly to the OSU Verilog models, so three edge settings were tried:

| SDF | Log | Path delays annotated | Result |
|---|---|---|---|
| Default (`posedge` on IOPATH) | `sim/xcelium_pnr_sdf_flat_posedge.log` | 78.85% | TEST FAILED: 3 errors, timing violations |
| `-edges noedge` | `sim/xcelium_pnr_sdf_flat_noedge.log` | 100% | TEST PASSED, but hold violations from merged rise/fall checks |
| `-edges check_edge` | `sim/xcelium_pnr_sdf_flat.log` | 100% | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

With the default SDF, the cell models' `(A *> Y)` paths do not match the edge-qualified IOPATH entries. Unannotated paths keep the model's default delays, which causes false setup failures. `noedge` annotates every path but merges the rising and falling hold checks, so it is pessimistic. `check_edge` keeps edges only on timing checks and is the correct setting.

The `check_edge` run's per-frame numbers are identical to RTL and to both synthesis netlists. It annotates 100% of 51,729 path delays and 27,492 timing checks. Its only warnings are 130 `SDFNDP` (negative delays set to 0).

## Hierarchical netlist, fixed pins and block guides (2026-11-28)

Changes: the hierarchical netlist from `syn/results.md`, pins placed and fixed with `editPin`, one soft `createGuide` per block, and `write_sdf -edges check_edge`. Reports are in `pnr/reports/`, including `innovus.log`.

| Metric | Flat, auto pins (2026-11-23) | Hierarchical, fixed pins and guides |
|---|---|---|
| Setup WNS / TNS at 5 ns | +0.006 ns / 0 | +0.077 ns / 0 |
| Hold WNS / TNS | +0.006 ns / 0 | +0.014 ns / 0 |
| `verify_drc` | No DRC violations | No DRC violations |
| `verifyConnectivity` | No problems or warnings | No problems or warnings |
| Cells / gate equivalents | 22,665 / 29,234 | 23,008 / 29,549 |
| Cell area (no fillers) | 82,319 um^2 | 83,205 um^2 |
| Core / chip area | 126,981 / 141,741 um^2 | 127,387 / 142,169 um^2 |
| Die | about 377 x 376 um | 378.3 x 375.8 um |
| Density | 65.0% (96.4% with fillers) | 65.5% (96.3% with fillers) |
| Total wire length | 303,730 um | 305,305 um |
| Power, default activity | 49.9 mW | 50.2 mW (63.8% internal, 35.2% switching, 1.0% leakage) |
| `max_cap` entries (library artifact) | 5,540 | 5,365 |
| Innovus run time | about 18 min | 18 min 49 s |

The worst setup path is in `u_tw64` in both runs: the index register through the twiddle ROM, multiply, and round/saturate to an output register. Setup slack improved by 71 ps, which puts the zero-margin clock limit at about 221 MHz. The 343 extra cells are likely buffers at block edges, where the guides keep each block's cells together (not broken down by cell type).

### Pin placement

All pins are fixed. Spacing is 2.09 um because Innovus snaps to the 0.19 um metal3 track grid.

| Pin | Edge, layer | Position (um) |
|---|---|---|
| `in_valid` | East (x = 378.29), metal3 | y = 204.7 |
| `in_data[15]` to `in_data[0]` | East, metal3 | y = 202.6 down to 171.3 |
| `out_valid` | West (x = 0), metal3 | y = 205.9 |
| `out_sof` | West, metal3 | y = 203.8 |
| `out_data[15]` to `out_data[0]` | West, metal3 | y = 201.7 down to 170.3 |
| `clk` | North, metal2 | x = 189.0 |
| `rst_n` | South, metal2 | x = 189.3 |

### Block guides

Boxes are fractions of the core (core 10.07 to 368.22 um in x, 10.07 to 365.75 um in y).

| Block | Guide (llx, lly to urx, ury, um) |
|---|---|
| `u_reorder` | 10.1, 170.1 to 267.9, 365.8 |
| `u_st1` | 267.9, 170.1 to 368.2, 365.8 |
| `u_st2` | 296.6, 10.1 to 368.2, 170.1 |
| `u_tw64` | 192.7, 10.1 to 296.6, 170.1 |
| `u_st3` | 153.3, 10.1 to 192.7, 170.1 |
| `u_st4` | 121.1, 10.1 to 153.3, 170.1 |
| `u_tw16` | 49.5, 10.1 to 121.1, 170.1 |
| `u_st5` | 10.1, 10.1 to 49.5, 90.1 |
| `u_st6` | 10.1, 90.1 to 49.5, 170.1 |

`u_deser`, `u_ser`, and `u_ctrl` are unguided.

### Post-route SDF simulation

| Run | Log | Result |
|---|---|---|
| Post-route SDF (`fft64_top_pnr.sdf`, `check_edge`) | `sim/xcelium_pnr_sdf.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

The SDF comes straight from the script with no manual rewrite. It annotates 100% of 51,979 path delays and 27,492 timing checks. Its only warnings are 148 `SDFNDP` (negative delays set to 0). The per-frame numbers are identical to RTL.

## GDSII, Calibre DRC and LVS (2026-11-28)

### GDS layer numbers

The first GDS from both runs used the OSU kit's `osu_soc/flow/gds2_encounter.map` (metal1 = 49, metal2 = 51, metal3 = 62) and the cell GDS in `osu_soc/lib/source/gds/`, which also does not use FreePDK45 numbers (no poly on 9, no metal1 on 11). The FreePDK45 Calibre deck reads metal1 as 11, poly as 9, and so on, so neither part of that GDS could be checked. The OSU map also names the via1 layer `via` while the LEF calls it `via1`, so via1 was missing from that GDS entirely.

Fix, with no change to the routed design:

| Part | File |
|---|---|
| Routing layers to FreePDK45 numbers (metal1-metal10 = 11-29, via1-via9 = 12-28) | `pnr/freepdk45_stream.map` |
| Cell layouts streamed from the OSU Virtuoso library (`osu_soc/lib/freepdk45_cells`) with FreePDK45 numbers, 33 cells, 0 errors | `pnr/cells/gscl45nm_freepdk45.gds`, made by `pnr/export_cells.sh` |
| GDS re-streamed from `out/fft64_top_routed.enc` at 2000 units per um (the cell GDS unit, so no rounding) | `pnr/stream_gds.tcl` |

`pnr/innovus.tcl` now uses the same map, cell GDS, and units, so a full run writes the corrected GDS directly.

### Calibre DRC

FreePDK45 deck `ncsu_basekit/techfile/calibre/calibreDRC.rul`, Calibre 2019.4, run with `pnr/calibre/run_drc.sh`. Summary in `pnr/calibre/drc_guided/`.

167 rule checks ran in 12 s and produced 449 results. All spacing, width, enclosure, grid, and antenna checks pass except three wide-metal spacing rules:

| Rule | Results | Cause |
|---|---|---|
| Metal1.5 (metal1 wider than 0.09 um and longer than 0.3 um needs 0.09 um spacing) | 407 | Inside every `NAND3X1` instance (407 in the design). The cell alone fails the same rule. Library layout defect. |
| Metal1.5 | 6 | Where `BUFX2` abuts `BUFX2` or `AND2X2`: metal1 near both cell edges ends up 0.0875 um apart. Library abutment defect. |
| Metal6.8 and Metal5.8 (metal wider than 1.5 um needs 1.5 um spacing) | 34 + 2 | Power ring: 2 um wide rings at 1 um spacing in `innovus.tcl`. |

DRC of each library cell alone: 31 of 33 cells are clean. `NAND3X1` and `DFFNEGX1` each have one Metal1.5 result (`DFFNEGX1` is not used).

### Calibre LVS

FreePDK45 deck `calibreLVS.rul` with `vdd`/`gnd` added as power and ground names, run with `pnr/calibre/run_lvs.sh`. The source netlist is the P&R netlist `out/fft64_top_pnr.v` converted by `v2lvs` against an LVS copy of the OSU `cells.sp` (`pnr/calibre/make_cells_lvs.sh`). Report in `pnr/calibre/lvs_guided/mask.lvs.rep`.

Result: CORRECT. 39 ports, 48,868 nets, and 101,903 devices after reduction match between layout and source. The only message is the informational warning "Unbalanced smashed mosfets were matched."

Two changes in the LVS copy of `cells.sp`:

| Change | Why |
|---|---|
| `nmos`/`pmos` renamed to `NMOS_VTL`/`PMOS_VTL` | The OSU cells have no threshold-voltage layer, so the deck extracts them as its VTL devices. |
| `FAX1` PMOS widths 4.8 um to 1.2 um and 3.6 um to 0.9 um | `cells.sp` has these 4 times too large. The OSU extracted netlist of the same layout (`osu_soc/lib/source/netlists/FAX1.pex.netlist`) has 1.2 um and 0.9 um, matching the layout. |

Before the `FAX1` correction LVS matched every net and device but reported width property errors on all 1,175 `FAX1` instances (`pnr/calibre/lvs_guided/mask.lvs.rep.osu_widths`).

## DRC fixes, final layout (2026-11-28)

Changes for the three DRC causes above:

| Change | File | Clears |
|---|---|---|
| `NAND3X1` set to dont_use in Genus and Innovus | `syn/genus.tcl`, `pnr/innovus.tcl` | 407 + 3 |
| `specifyCellPad BUFX2 -left 1 -right 1` | `pnr/innovus.tcl` | 6 |
| Power ring spacing 1 um to 1.5 um | `pnr/innovus.tcl` | 36 |

The first run had only the Genus dont_use. Innovus added 3 `NAND3X1` during post-route optimization, leaving 3 Metal1.5 results (`pnr/calibre/drc_pad/`). The final run adds the Innovus dont_use. Reports are in `pnr/reports_final/` and `pnr/calibre/drc/`, `pnr/calibre/lvs/`.

| Metric | Guided run | Final |
|---|---|---|
| Setup WNS at 5 ns | +0.077 ns | +0.027 ns |
| Hold WNS | +0.014 ns | +0.010 ns |
| `verify_drc` / `verifyConnectivity` | Clean | Clean |
| Calibre DRC | 449 results | 0 results (167 rules) |
| Calibre LVS | CORRECT | CORRECT (39 ports, 48,896 nets, 102,465 devices) |
| Cells / gate equivalents | 23,008 / 29,549 | 23,039 / 29,578 |
| Cell area | 83,205 um^2 | 83,287 um^2 |
| Die | 378.3 x 375.8 um | 378.5 x 375.8 um |
| Density | 65.5% | 65.5% |
| Total wire length | 305,305 um | 299,329 um |
| Power, default activity | 50.2 mW | 50.3 mW |

The worst setup path is still in `u_tw64` (index register through the twiddle ROM and multiplier). Slack is lower than the guided run but positive, and the zero-margin clock limit is about 219 MHz.

| Run | Log | Result |
|---|---|---|
| Post-route SDF | `sim/xcelium_pnr_sdf_final.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

100% of 51,921 path delays and 27,492 timing checks are annotated. Warnings are 109 `SDFNDP` only. Per-frame numbers are identical to RTL.
