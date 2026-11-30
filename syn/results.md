# Synthesis Results

Gate-level simulations of the Genus netlist from `syn/genus.tcl`, run with Xcelium 26.03 and `tb_fft64_top`. Cells are the OSU FreePDK45 `gscl45nm` library. RTL results are in `tb/results.md`.

## Flat netlist (2026-11-20 to 2026-11-22)

Reports are in `syn/reports/`. Logs are in `sim/`.

| Run | Log | Result |
|---|---|---|
| Gate-level, zero delay (`-nospecify`) | `sim/xcelium_gate_func.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64 |
| Gate-level, SDF delays at 200 MHz | `sim/xcelium_gate_sdf.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

Both runs report the same per-frame numbers as RTL:

| Frame | Input | Max error (LSB) | SNR (dB) |
|---|---|---|---|
| 0 | Impulse | 0.00 | 156.2 |
| 1 | DC | 0.00 | 168.3 |
| 2 | Complex tone, bin 5 | 1.37 | 73.7 |
| 3 | Real cosine, bin 13 | 1.42 | 68.3 |
| 4 | Nyquist | 1.00 | 84.3 |
| 5 | Random full scale | 2.91 | 70.3 |

The SDF run annotates 99.96% of path delays and 100% of timing checks using `MAXIMUM` delays (`tb/sdf_annotate_fft64.v`). The warnings in its log are `SDFNL1` and `SDFNDP`: negative setup, hold, or delay values from the library that the simulator sets to 0, which makes the checks slightly stricter.

The zero delay run used the first netlist (0.1 ns clock uncertainty). The SDF run used the final netlist (0.4 ns clock uncertainty), so it also covers the zero delay check for that netlist.

## Hierarchy kept in synthesis (2026-11-28)

Change: `set_db auto_ungroup none` in `syn/genus.tcl`. Genus keeps the 12 RTL instances as separate modules instead of flattening them, so Innovus can place each block in its own guide. Reports are in `syn/reports_hier/`.

| | Flat | Hierarchical |
|---|---|---|
| Setup slack at 5 ns | +38 ps | +11 ps |
| Violating paths | 0 | 0 |
| Cells | 26,910 | 26,895 |
| Flip-flops | 4,582 | 4,582 |
| Cell area (um^2) | 99,840 | 99,863 |
| Power, default activity (mW) | 23.5 | 23.3 |
| Modules in netlist | 1 | 20 |

The worst path is the same in both: `u_tw16` index register to the `u_tw16` output register, through the twiddle decode, multiply, and final adder. It is 27 ps longer because Genus no longer optimizes across block edges. With the 0.4 ns uncertainty the real margin is still about 410 ps.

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

| Run | Log | Result |
|---|---|---|
| Gate-level, zero delay (`-nospecify`) | `sim/xcelium_gate_func_hier.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64 |
| Gate-level, SDF delays at 200 MHz | `sim/xcelium_gate_sdf_hier.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

Both runs' per-frame numbers are identical to the flat netlist. The SDF run annotates 99.96% of path delays (55,692 of 55,716) and 100% of the 27,492 timing checks. The warnings are the same library `SDFNL1` and `SDFNDP` messages as the flat run.

## NAND3X1 removed (2026-11-28)

Change: `NAND3X1` set to dont_use in `syn/genus.tcl`. The cell layout fails FreePDK45 DRC rule Metal1.5 (`pnr/results.md`). Reports are in `syn/reports_final/`.

| | Hierarchical | Final |
|---|---|---|
| Setup slack at 5 ns | +11 ps | +32 ps |
| Cells | 26,895 | 26,962 |
| `NAND3X1` cells | 407 | 0 |
| Cell area (um^2) | 99,863 | 100,004 |
| Power, default activity (mW) | 23.3 | 23.6 |

| Run | Log | Result |
|---|---|---|
| Gate-level, zero delay (`-nospecify`) | `sim/xcelium_gate_func_final.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64 |
| Gate-level, SDF delays at 200 MHz | `sim/xcelium_gate_sdf_final.log` | TEST PASSED: 6 frames within 4 LSB of DFT/64, 0 timing violations |

Per-frame numbers are identical to the earlier netlists. The SDF run annotates 99.96% of path delays and 100% of timing checks.
