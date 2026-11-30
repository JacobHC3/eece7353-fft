# Place and Route Results

Innovus 26.10 runs of `pnr/innovus.tcl` on the final Genus netlist, post-route simulation in Xcelium 26.03 with `tb_fft64_top`, and Calibre 2019.4 DRC and LVS with the FreePDK45 decks. Final reports are in `pnr/reports_final/`, `pnr/calibre/drc/` and `pnr/calibre/lvs/`. Reports and logs from earlier runs are in commit `060367f`.

## Final layout

| Metric | Result |
|---|---|
| Setup WNS at 5 ns | +0.027 ns, 0 violating paths |
| Hold WNS | +0.010 ns, 0 violating paths |
| `verify_drc` / `verifyConnectivity` | Clean |
| Calibre DRC | 0 results, 167 rules |
| Calibre LVS | CORRECT: 39 ports, 48,896 nets, 102,465 devices |
| Cells / gate equivalents | 23,039 / 29,578 |
| Cell area (no fillers) | 83,287 um^2 |
| Core / chip area | 127,454 / 142,240 um^2 |
| Die | 378.5 x 375.8 um |
| Density | 65.5% |
| Total wire length | 299,329 um |
| Power, default activity | 50.3 mW |
| Innovus run time | 17 min 46 s |

The worst setup path is in `u_tw64` (index register through the twiddle ROM and multiplier). The zero-margin clock limit is about 219 MHz. The `max_cap` entries in the setup summary come from library outputs with `max_capacitance : 0`, not real overloads.

| Run | Log | Result |
|---|---|---|
| Post-route SDF | `sim/xcelium_pnr_sdf_final.log` | TEST PASSED, 0 timing violations, per-frame numbers identical to RTL |

100% of 51,921 path delays and 27,492 timing checks are annotated. Warnings are 109 `SDFNDP` (negative delays set to 0).

## Pins

All pins are fixed. Bus spacing is 2.09 um, snapped to the 0.19 um metal3 track grid.

| Pin | Edge, layer | Position (um) |
|---|---|---|
| `in_valid` | East (x = 378.29), metal3 | y = 204.7 |
| `in_data[15]` to `in_data[0]` | East, metal3 | y = 202.6 down to 171.3 |
| `out_valid` | West (x = 0), metal3 | y = 205.9 |
| `out_sof` | West, metal3 | y = 203.8 |
| `out_data[15]` to `out_data[0]` | West, metal3 | y = 201.7 down to 170.3 |
| `clk` | North, metal2 | x = 189.0 |
| `rst_n` | South, metal2 | x = 189.3 |

Positions are from the guided run; the final run uses the same `editPin` commands.

## Block guides

Soft guides, so the placer can move cells out when timing needs it. Boxes are fractions of the core (llx, lly, urx, ury).

| Block | Guide |
|---|---|
| `u_reorder` | 0.00, 0.45, 0.72, 1.00 |
| `u_st1` | 0.72, 0.45, 1.00, 1.00 |
| `u_st2` | 0.80, 0.00, 1.00, 0.45 |
| `u_tw64` | 0.51, 0.00, 0.80, 0.45 |
| `u_st3` | 0.40, 0.00, 0.51, 0.45 |
| `u_st4` | 0.31, 0.00, 0.40, 0.45 |
| `u_tw16` | 0.11, 0.00, 0.31, 0.45 |
| `u_st5` | 0.00, 0.00, 0.11, 0.225 |
| `u_st6` | 0.00, 0.225, 0.11, 0.45 |

`u_deser`, `u_ser` and `u_ctrl` are unguided.

## GDSII

| Part | File |
|---|---|
| Routing layers to FreePDK45 numbers (metal1-10 = 11-29, via1-9 = 12-28) | `pnr/freepdk45_stream.map` |
| Cell layouts from the OSU Virtuoso library with FreePDK45 numbers | `pnr/cells/gscl45nm_freepdk45.gds` (`pnr/export_cells.sh`) |
| Re-stream from the routed checkpoint at 2000 units per um | `pnr/stream_gds.tcl` |

The OSU `gds2_encounter.map` and cell GDS use other layer numbers than the FreePDK45 Calibre deck, and the map drops via1.

## LVS cell netlist

`pnr/calibre/make_cells_lvs.sh` makes an LVS copy of the OSU `cells.sp`:

| Change | Why |
|---|---|
| `nmos`/`pmos` to `NMOS_VTL`/`PMOS_VTL` | The cells have no threshold-voltage layer, so the deck extracts VTL devices |
| `FAX1` PMOS widths 4.8 to 1.2 um, 3.6 to 0.9 um | `cells.sp` is 4 times too large; `osu_soc/lib/source/netlists/FAX1.pex.netlist` matches the layout |

## Run history

| Run | Change | Setup / hold WNS (ns) | Cell area (um^2) | Wire (um) | Calibre DRC |
|---|---|---|---|---|---|
| Flat (2026-11-23) | First run, auto-placed pins | +0.006 / +0.006 | 82,319 | 303,730 | Not run |
| Guided (2026-11-28) | Hierarchical netlist, fixed pins, block guides | +0.077 / +0.014 | 83,205 | 305,305 | 449 |
| Final (2026-11-28) | DRC fixes below | +0.027 / +0.010 | 83,287 | 299,329 | 0 |

All runs pass post-route SDF simulation with 0 timing violations. The flat run showed that the default `write_sdf` annotates only 78.85% of path delays and fails; `-edges check_edge` annotates 100%.

DRC fixes for the guided run's 449 results:

| Rule | Results | Cause | Fix |
|---|---|---|---|
| Metal1.5 | 407 | Inside every `NAND3X1` (library defect) | dont_use in Genus and Innovus |
| Metal1.5 | 6 | `BUFX2` abutment (library defect) | `specifyCellPad BUFX2 -left 1 -right 1` |
| Metal5.8, Metal6.8 | 36 | Power ring spacing 1 um | Spacing 1.5 um |

With only the Genus dont_use, Innovus added 3 `NAND3X1` during optimization, so the Innovus `setDontUse` is also needed.
