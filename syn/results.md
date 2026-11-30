# Synthesis Results

Genus runs of `syn/genus.tcl` with the OSU FreePDK45 `gscl45nm` library at 5 ns (200 MHz). Gate-level simulations use Xcelium 26.03 and `tb_fft64_top`. Final reports are in `syn/reports_final/`. Reports and logs from earlier runs are in commit `060367f`.

## Final netlist

| Metric | Result |
|---|---|
| Setup slack at 5 ns | +32 ps, 0 violating paths |
| Cells / flip-flops | 26,962 / 4,582 |
| Cell area | 100,004 um^2 |
| Power, default activity | 23.6 mW |
| Modules in netlist | 20 |

| Run | Log | Result |
|---|---|---|
| Gate-level, zero delay | `sim/xcelium_gate_func_final.log` | TEST PASSED, per-frame numbers identical to RTL |
| Gate-level, SDF at 200 MHz | `sim/xcelium_gate_sdf_final.log` | TEST PASSED, 0 timing violations |

The SDF run annotates 99.96% of path delays and 100% of timing checks with `MAXIMUM` delays (`tb/sdf_annotate_fft64.v`). The `SDFNL1` and `SDFNDP` warnings are negative library values set to 0.

Area by block:

| Block | Module | Area (um^2) | Share |
|---|---|---|---|
| `u_reorder` | reorder_buf | 40,022 | 40.1% |
| `u_st1` | bf1, DELAY 32 | 14,943 | 15.0% |
| `u_tw64` | cmult_w64 | 12,645 | 12.7% |
| `u_tw16` | cmult_w16 | 9,409 | 9.4% |
| `u_st2` | bf2, DELAY 16 | 8,567 | 8.6% |
| `u_st3` | bf1, DELAY 8 | 4,848 | 4.9% |
| `u_st4` | bf2, DELAY 4 | 3,523 | 3.5% |
| `u_st5` | bf1, DELAY 2 | 2,333 | 2.3% |
| `u_st6` | bf2, DELAY 1 | 2,264 | 2.3% |
| `u_deser` | in_deser | 601 | 0.6% |
| `u_ser` | out_ser | 582 | 0.6% |
| `u_ctrl` | fft_ctrl | 127 | 0.1% |

From the hierarchical run, before `NAND3X1` was removed.

## Run history

| Run | Change | Slack | Cells | Area (um^2) | Power (mW) |
|---|---|---|---|---|---|
| Flat (2026-11-22) | 0.4 ns clock uncertainty, split SDF checks | +38 ps | 26,910 | 99,840 | 23.5 |
| Hierarchical (2026-11-28) | `set_db auto_ungroup none` | +11 ps | 26,895 | 99,863 | 23.3 |
| Final (2026-11-28) | `NAND3X1` dont_use (fails Calibre DRC Metal1.5) | +32 ps | 26,962 | 100,004 | 23.6 |

All three netlists pass both gate-level simulations with the same per-frame numbers. The hierarchical run loses cross-boundary optimization, which cost 27 ps on the worst path (`u_tw16` index register through the multiplier).
