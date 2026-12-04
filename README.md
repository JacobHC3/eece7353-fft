# EECE 7353 FFT Accelerator

This branch holds the clock gating version. A 64-point FFT accelerator chip for EECE 7353 (VLSI Design), Fall 2026, by Jacob Collier and Catalina Buitano. It takes a stream of 16-bit complex samples and outputs the 64-point FFT of every frame in natural bin order, using a radix-2^2 single-path delay feedback pipeline at 200 MHz. The design is taken from Verilog through synthesis, place and route, and Calibre DRC and LVS to a GDSII layout in the OSU FreePDK45 45 nm standard cell library.

## Status

| Stage | Tool | Result | Details |
| --- | --- | --- | --- |
| RTL | iverilog, Xcelium | All 11 testbenches pass | `tb/results.md` |
| Synthesis | Genus | 200 MHz met, +446 ps slack | `results_comparison.md` |
| Gate-level simulation | Xcelium | Pass, zero delay and SDF | `results_comparison.md` |
| Place and route | Innovus | 200 MHz met, setup +0.101 ns, hold +0.001 ns | `results_comparison.md` |
| Post-route simulation | Xcelium | Pass, 0 timing violations | `results_comparison.md` |
| DRC | Calibre | 0 results | `results_comparison.md` |
| LVS | Calibre | CORRECT | `results_comparison.md` |

## Repository Layout

```
eece7353-fft/
├── rtl/                 Verilog source for the chip
├── tb/                  Self-checking testbenches and SDF annotation wrappers
├── sim/                 Simulation logs (RTL, gate-level, post-route)
├── syn/                 Genus synthesis script, constraints, netlist, reports
│   ├── netlist/         Final gate-level netlist and SDF
│   └── reports_*/       Area, timing, power, and gate reports
├── pnr/                 Innovus place and route, GDSII stream, Calibre
│   ├── cells/           OSU cell layouts with FreePDK45 layer numbers
│   ├── calibre/         DRC and LVS scripts, rule wrappers, and results
│   └── reports_*/       Timing, power, DRC, and connectivity reports
├── docs/                Project proposal
├── references/          Reference papers cited in SPEC.md
├── Makefile             Local RTL simulation and lint
├── SPEC.md              Chip specification
├── results_comparison.md Baseline and improved design results
└── CHANGELOG.md         History of changes and decisions
```

### rtl/

| File | Contents |
| --- | --- |
| `fft64_top.v` | Top level module, connects all blocks |
| `fft_defs.vh` | Shared parameters (`FFT_SIZE`, `DATA_W`, `INDEX_W`, `CNT_W`) |
| `fft_ctrl.v` | 7-bit input word counter FFT control module |
| `in_deser.v` | Input deserializer that puts two input words into one complex sample |
| `bf1.v`, `bf2.v` | Butterfly stages 1 and 2 |
| `delay_line.v` | Shift register used inside each butterfly |
| `cmult_w64.v`, `twiddle_rom_w64.v` | General twiddle multiplier after stage 2 and its ROM, which stores 0 to 45 degrees and builds the rest by symmetry |
| `cmult_w16.v` | Constant twiddle multiplier after stage 4 |
| `reorder_buf.v` | Reorders last stage outputs into bit-reversed to natural order buffer, one gated clock per row |
| `clk_gate.v` | Latch and AND gate clock gate used by `reorder_buf.v` |
| `out_ser.v` | Output serializer that splits each result into two output words per sample |

### tb/

| File | Contents |
| --- | --- |
| `tb_<block>.v` | Each blocks self checking test bench, prints TEST PASSED or TEST FAILED |
| `tb_fft64_top.v` | Full chip test, 6 frames checked against a direct DFT/64 |
| `tb_fft64_reset.v` | Mid-frame reset test, then 4 frames checked against DFT/64 |
| `sdf_annotate_fft64.v` | Loads the synthesis SDF for gate-level simulation |
| `sdf_annotate_fft64_pnr.v` | Loads the post-route SDF |
| `results.md` | What each testbench checks and its result |

### syn/

| File | Contents |
| --- | --- |
| `genus.tcl` | Synthesis script |
| `fft64_top.sdc` | Timing constraints (5 ns clock) |
| `netlist/` | `fft64_top_netlist.v` and `fft64_top.sdf` used for PNR and gate-level simulation |
| `reports_final/`, `reports_cats/`, `reports_cg/` | Genus reports for the baseline, split multiplier and clock gating netlists |
| `results.md` | Synthesis results and run history |

### pnr/

| File | Contents |
| --- | --- |
| `innovus.tcl`, `mmmc.tcl` | Place and route script and timing setup |
| `freepdk45_stream.map` | GDS layer numbers that match the FreePDK45 Calibre deck |
| `cells/gscl45nm_freepdk45.gds` | Cell layouts merged into the final GDS |
| `export_cells.sh` | Regenerates `cells/` from the OSU Virtuoso library |
| `stream_gds.tcl` | Rewrites the GDS from a saved design without rerunning P&R |
| `calibre/` | `run_drc.sh`, `run_lvs.sh`, `make_cells_lvs.sh`, and the final DRC and LVS results |
| `reports_final/`, `reports_cats/`, `reports_cg/` | Innovus reports for the baseline, split multiplier and clock gating layouts |
| `results.md` | P&R, DRC, and LVS results and run history |

## Layout

| Placed design | Block placement |
| --- | --- |
| ![Placed chip with trial routing](docs/images/chip_placed.png) | ![Block regions in the Innovus amoeba view](docs/images/chip_blocks.png) |
| Full chip after placement in Innovus. Power ring and metal6 stripes in orange, input pins on the right edge, output pins on the left, clk and rst_n on the top and bottom. | Individual block locations on the layout. `u_reorder` takes the largest area on the top left, and the pipeline runs from `u_st1` on the right down and across to `u_st6` on the left. |
| ![Standard cells only](docs/images/chip_cells.png) | ![2.5D view of the GDS in KLayout](docs/images/gds_2p5d.png) |
| Standard cells with the wires hidden. | 2.5D view of a representative part of the final GDS in Innovus, with layer heights stretched 5x. Power straps on top, signal routing in the middle, standard cells at the bottom. |

| Clock routing | Critical path |
| --- | --- |
| ![Clock nets highlighted in the layout](docs/images/clock_nets.png) | ![Worst setup path highlighted in the layout](docs/images/critical_path.png) |
| Clock nets after clock tree synthesis, spreading from the `clk` pin at the top. The bottom left (`u_tw16`) and bottom middle (`u_tw64`) are mostly multiplier logic with few flip-flops, so little clock reaches them. | Worst setup path after routing, slack +0.027 ns, inside `u_tw64`. It runs from the index register through the twiddle ROM, the multiplier and the rounding logic to the output register, 89 logic levels and about 1,088 um of wire. |

![Clock tree in the CCOpt Clock Tree Debugger](docs/images/clock_tree.png)

Clock tree from the `clk` pin (top) through three buffer levels (green) to about 4,600 flip-flops (red). The vertical axis is clock arrival time in ns. The clock reaches the flip-flops between about 0.24 and 0.30 ns, so skew is about 60 ps.

## Viewing the Layout

| Tool | Steps |
| --- | --- |
| Innovus GUI | From `pnr/`, run `innovus`, then `restoreDesign out/fft64_top_routed.enc.dat fft64_top` |
| KLayout | Copy `pnr/out/fft64_top.gds` to your laptop, then `klayout fft64_top.gds` and press `*` to show the full hierarchy |

## Team Workflow

| Phase | Who | Work | Branch |
| --- | --- | --- | --- |
| Baseline design | Jacob | First RTL for all blocks and the self-checking testbenches | `main` |
| Baseline flow | Jacob | Synthesis, gate-level simulation, place and route, post-route simulation, GDSII, Calibre DRC and LVS on the baseline RTL | `main` |
| Initial improved design | Catalina | Split multiplier pipeline stages, gated `cmult_w16` registers, symmetric twiddle ROM from the proposal, mid-frame reset testbench | `cats-rtl-fixes`, `cats-twiddle-rom` |
| Full improved flow | Catalina | The same scripts from `main` run on the improved RTL, through P&R, DRC and LVS | `cats-full-flow` |
| Clock gating | Catalina | Gated clock per reorder buffer row, same flow | `cats-clock-gating` |

## Results Comparison

Same scripts on three RTL versions. Power uses default switching activity.

| Metric | Baseline (`main`) | Split multipliers ([`cats-full-flow`](https://github.com/JacobHC3/eece7353-fft/tree/cats-full-flow)) | Clock gating ([`cats-clock-gating`](https://github.com/JacobHC3/eece7353-fft/tree/cats-clock-gating)) |
| --- | --- | --- | --- |
| Synthesis slack | +32 ps | +492 ps | +446 ps |
| Synthesis area | 100,004 um^2 | 99,058 um^2 | 85,127 um^2 |
| Synthesis power | 23.6 mW | 24.0 mW | 17.0 mW |
| Setup / hold WNS | +0.027 / +0.010 ns | +0.005 / +0.009 ns | +0.101 / +0.001 ns |
| P&R cell area | 83,287 um^2 | 82,633 um^2 | 74,396 um^2 |
| Wire length | 299,329 um | 293,808 um | 270,832 um |
| P&R power | 50.3 mW | 51.0 mW | 43.8 mW |
| Simulations | Pass, 0 timing violations | Pass, 0 timing violations | Pass, 0 timing violations |
| Calibre DRC / LVS | 0 / CORRECT | 0 / CORRECT | 0 / CORRECT |

Split multipliers: a register inside each multiplier halves the longest path.

Clock gating: each reorder buffer row is clocked only when written, which cuts area 11% and power 13%.

## Documents

| File | Contents |
| --- | --- |
| `SPEC.md` | Parameters, pins, block interfaces, behavior, performance, verification plan, constraints |
| `CHANGELOG.md` | Changes and decisions by stage and date |
| `results_comparison.md` | Baseline, split multiplier and clock gating results |
| `tb/results.md` | RTL testbench results |
| `syn/results.md` | Synthesis and gate-level simulation results |
| `pnr/results.md` | Place and route, post-route simulation, DRC, and LVS results |
| `docs/2026-09-28 EECE7353 Project Proposal FFT Accelerator.pptx` | Original project proposal |
