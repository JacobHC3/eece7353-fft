# SPEC: 64-Point Radix-2^2 SDF FFT Accelerator

## 1. Purpose

The general operating principle of the chip is to take a stream of complex 16-bit samples and continuously output the 64-point DFT of each 64-sample frame, scaled by 1/64, with bins in natural order. It matches the specs listed in the proposal, running at 200 MHz, matches a reference DFT within 4 LSB, and passes synthesis, place and route, and Calibre DRC and LVS.

## 2. Top-Level Parameters

| Parameter | Value | Source |
| --- | --- | --- |
| Transform size | 64 points | Proposal |
| Architecture | Radix-2^2 single-path delay feedback (R2^2SDF), 6 butterfly stages | He and Torkelson, CICC 1998 |
| Data width and format | 16-bit two's complement, Q1.15 (range -1 to 1) | Proposal |
| Output scaling | DFT / 64 (each stage halves its result) | Prevents overflow without block floating point |
| Clock frequency | 200 MHz (5 ns) | Proposal |
| Sample rate | 100 MS/s (one complex sample per 2 clocks) | Real and imaginary share the 16-bit pins |
| Throughput | One frame every 128 clocks (640 ns), frames back to back | 64 samples x 2 clocks |
| Supply voltage | 1.1 V | `gscl45nm.lib` nominal |
| Library / corner | OSU FreePDK45 `gscl45nm`, typical corner, 27 C | `gscl45nm.lib` default operating conditions |
| Area | 74,396 um^2 cell area | `results_comparison.md` |
| Power | 43.8 mW at default switching activity | `results_comparison.md` |

## 3. Interfaces

### 3.1 Chip Pins

| Pin | Direction | Width | Function | Edge, Layer |
| --- | --- | --- | --- | --- |
| `clk` | In | 1 | 200 MHz clock | North, metal2 |
| `rst_n` | In | 1 | Synchronous active-low reset | South, metal2 |
| `in_valid` | In | 1 | High when `in_data` holds a valid word | East, metal3 |
| `in_data` | In | 16 | Real word, then imaginary word, of each sample | East, metal3 |
| `out_valid` | Out | 1 | High when `out_data` holds a valid word | West, metal3 |
| `out_data` | Out | 16 | Real word, then imaginary word, of each bin | West, metal3 |
| `out_sof` | Out | 1 | High on the real word of bin 0 (start of frame) | West, metal3 |

### 3.2 Protocol

- Each sample contains two words, real on an even word count then imaginary on the next. `in_valid` may drop between or inside samples and the word counter holds while it is low.
- Output bins come out in natural order, 0 to 63, real then imaginary, on two consecutive clock cycles.

### 3.3 Block Interfaces

All blocks except `fft_ctrl` and the serializers pass the same group of signals: `en`, `re[15:0]`, `im[15:0]`, `idx[5:0]`. `idx` is the sample's position in the frame and follows a sample through the pipeline.

| Instance | Module | Function | Latency |
| --- | --- | --- | --- |
| `u_ctrl` | `fft_ctrl` | 7-bit word counter, bit 0 is real or imaginary and bits 6:1 are the sample index | n/a |
| `u_deser` | `in_deser` | Pairs two input words into one complex sample | 1 clock after the imaginary word |
| `u_st1` | `bf1`, DELAY 32 | BF I | 32 samples + 1 clock |
| `u_st2` | `bf2`, DELAY 16 | BF II (adds the -j rotation) | 16 samples + 1 clock |
| `u_tw64` | `cmult_w64` | General twiddle multiply, W64 from `twiddle_rom_w64` | 2 clocks |
| `u_st3` | `bf1`, DELAY 8 | BF I | 8 samples + 1 clock |
| `u_st4` | `bf2`, DELAY 4 | BF II | 4 samples + 1 clock |
| `u_tw16` | `cmult_w16` | Constant twiddle multiply, W16 | 2 clocks |
| `u_st5` | `bf1`, DELAY 2 | BF I | 2 samples + 1 clock |
| `u_st6` | `bf2`, DELAY 1 | BF II | 1 sample + 1 clock |
| `u_reorder` | `reorder_buf` | Bit-reversed to natural order | 1 frame + 1 clock |
| `u_ser` | `out_ser` | Splits each sample into two output words | 1 clock (real), 2 clocks (imaginary) |

## 4. Behavior

### 4.1 Theory of Operation

The chip computes a DFT, which splits a block of 64 time samples into 64 frequency bins. Each bin shows how much of that frequency is in the input. The output of frame f is X[k] / 64 for k = 0 to 63, where X is the 64-point DFT of that frame.

The design is a streaming pipeline. Samples enter one at a time, each stage works on a different sample at the same time, and a new frame starts as soon as the last one ends. No frame has to be loaded in full before computations begin.

The pipeline only moves forward when new samples arrive. The results of a frame start coming out two frames after that frame starts going in, so the last real frame needs at least two more frames of input to get to the output.

### 4.2 Radix-2^2 Single-Path Delay Feedback

A direct 64-point DFT needs 4,096 complex multiplies. An FFT breaks the work into 6 stages of butterflies, where each butterfly adds and subtracts a pair of samples. This cuts the work to 192 butterflies and a few multiplies.

Radix-2^2 groups the stages in pairs. The first stage of a pair (BF I) only adds and subtracts. The second (BF II) can also multiply by -j, which is just a swap of the real and imaginary parts and a sign change, so it requires no multiplier.

Full twiddle multiplies are only needed between pairs. A 64-point design has three pairs, so it needs only two multipliers: one after stage 2 and one after stage 4.

Single-path delay feedback means each stage has one delay line that holds the first half of its samples until their partners arrive. The stage then outputs the sum right away and stores the difference in the delay line to send out DELAY samples later. All six delay lines together hold only 63 samples.

### 4.3 Datapath

`in_deser` -> BF I (32) -> BF II (16) -> x W64 -> BF I (8) -> BF II (4) -> x W16 -> BF I (2) -> BF II (1) -> reorder buffer -> `out_ser`

- BF II folds the -j rotation into its add and subtract by swapping real and imaginary, so no separate negation is needed.
- The W64 multiplier sits after stage 2. Its ROM stores the 0 to 45 degree values and builds the other angles by symmetry. The W16 multiplier after stage 4 only uses 3 constants (cos and sin of 22.5 deg and cos 45 deg), which synthesize as shift-and-add.

### 4.4 Control and Timing

- One 7-bit counter (`fft_ctrl`) counts input words while `in_valid` is high. Bit 0 picks real or imaginary, and bits 6:1 are the sample index.
- Each stage reads its own control bit from the `idx` that travels with the data. BF I uses bit log2(DELAY), and BF II also uses the next bit up for the -j rotation. No stage needs a separate counter.
- Reset is synchronous and active low. It clears the counter, all valid flags and output registers. Delay line contents are not cleared, but the `primed` flag in each butterfly blocks output until the line has filled.

### 4.5 Calculations

| Point | Rule |
| --- | --- |
| Butterfly add/subtract | 17-bit result, then drop bit 0 (divide by 2), so it cannot overflow |
| -j rotation of -32768 | Done inside the 17-bit add, so it does not wrap |
| Twiddle values | Q1.15. +1.0 is clamped to `0x7fff`, and -1.0 is `0x8000` |
| Multiplier output | 33-bit sum of products, + 16384, take bits 30:15 (round half up), saturate to 16 bits |
| Multiplier pipeline | Products and sum in the first stage, rounding and saturation in the second |

### 4.6 Output Ordering

The last stage produces bins in bit-reversed order. `reorder_buf` holds one 64 x 32-bit frame in flip-flops and reuses the same memory for every frame. It reads the old bin at an address and writes the new one there in the same clock.

The address order alternates between bit-reversed and natural each frame, so only one buffer is needed.

Each row has its own gated clock (`clk_gate`), so only the row being written is clocked.

## 5. Performance

| Metric | Value | Source |
| --- | --- | --- |
| Clock | 200 MHz met after P&R, setup slack +0.101 ns, hold slack +0.001 ns | `results_comparison.md` |
| Fastest clock with no uncertainty margin | About 222 MHz | Post-route worst path |
| Throughput | 100 MS/s, one 64-point FFT every 640 ns (1.56 million frames/s) | 2 clocks per sample |
| Latency | First output of a frame 2 frames + 12 clocks after its first input (268 clocks, 1.34 us, at full input rate) | Measured in `tb_fft64_top` with and without idle input clocks |
| Worst error | 2.91 LSB over all test frames (limit 4 LSB) | `tb/results.md` |
| SNR on non-trivial inputs | 68.3 to 84.3 dB | `tb/results.md` |
| Effective bits | About 11 bits on full-scale random input (70.3 dB) | (SNR - 1.76) / 6.02 |
| Power | 43.8 mW at default switching activity | `results_comparison.md` |
| Energy per FFT | About 28 nJ (43.8 mW x 640 ns) | Estimate, default activity |
| Cell area | 74,396 um^2 | `results_comparison.md` |

Results by test frame. Same for gate level and post-route simulations.

| Frame | Input | Max Error (LSB) | SNR (dB) | Significance |
| --- | --- | --- | --- | --- |
| 0 | Impulse | 0.00 | 156.2 | Every bin is routed to the right output |
| 1 | DC | 0.00 | 168.3 | All energy lands in bin 0 |
| 2 | Complex tone, bin 5 | 1.37 | 73.7 | A single peak in the right bin |
| 3 | Real cosine, bin 13 | 1.42 | 68.3 | Matching peaks in bins 13 and 51 |
| 4 | Nyquist | 1.00 | 84.3 | The highest frequency bin works |
| 5 | Random full scale | 2.91 | 70.3 | Worst case stays under the 4 LSB limit |

Error is the largest difference between the chip and an exact DFT/64, counted in steps of the last bit. Frames 0 and 1 are exact because their values do not need rounding.

A SNR of about 70 dB is what 16-bit data rounded at six stages should give, which means about 11 of the 16 bits are still accurate.

## 6. Verification Plan and Results

| Level | Testbench / Run | Pass Criteria | Result |
| --- | --- | --- | --- |
| Block RTL | `tb/tb_<block>.v`, iverilog (`make sim TB=tb_<block>`) | Self-checking, prints TEST PASSED | All 10 pass |
| Chip RTL | `tb/tb_fft64_top.v`, iverilog and Xcelium | 6 frames within 4 LSB of DFT/64 | Pass |
| Chip reset | `tb/tb_fft64_reset.v`, iverilog | `out_valid` low during a mid-frame reset, then 4 frames within 4 LSB | Pass |
| Gate level, zero delay | Genus netlist | Same as RTL | Pass |
| Gate level, SDF | Genus SDF at 200 MHz | Same as RTL, 0 timing violations | Pass |
| Post-route, SDF | Innovus netlist and SDF | Same as RTL, 0 timing violations | Pass |
| Physical | Calibre DRC and LVS, FreePDK45 decks | 0 DRC results, LVS CORRECT | Pass |

Test frames included in `tb_fft64_top` check the following cases: impulse, DC, complex tone at bin 5, real cosine at bin 13, Nyquist, random full scale. The input has an idle clock after every eleventh word to check stalls.

## 7. Constraints

- Timing: 5 ns clock, 0.4 ns setup uncertainty in synthesis and P&R, 0.05 ns hold uncertainty in P&R, 0.5 ns input and output delay.
- Library: no SRAM or memory compiler, so all storage is flip-flops. No clock gating cell, so `clk_gate` is built from a latch and an AND gate. `NAND3X1` is not used (its layout fails DRC rule Metal1.5) and `BUFX2` gets 1 um padding on each side.
- Floorplan: 70% utilization, 10 um core margin, power ring on metal5/metal6, metal6 stripes.
- Coding: synthesizable Verilog-2005, every signal declared before use, Verilator lint clean.
- Area: the proposal estimated about 37,000 um^2 of cells. The result is 74,396 um^2 after P&R. The OSU cells are larger than the Nangate cells the estimate used, and the library has no flip-flop with an enable, so every stored bit needs extra gates. In the baseline, the reorder buffer alone is 40,801 um^2 against an estimate of 16,800. Clock gating its rows removes the enable gates on those 2,048 bits.

## References

1. S. He, M. Torkelson, "Design and implementation of a 1024-point pipeline FFT processor," Proc. IEEE Custom Integrated Circuits Conf., pp. 131-134, 1998. (`references/he1998_1024pt_pipeline_fft.pdf`)
2. G. K. Ganjikunta, S. K. Sahoo, "An area-efficient and low-power 64-point pipeline Fast Fourier Transform for OFDM applications," Integration, the VLSI Journal, vol. 57, pp. 125-131, 2017. (`references/ganjikunta2017_64pt_pipeline_fft.pdf`)
3. K. Maharatna, E. Grass, U. Jagdhold, "A 64-point Fourier transform chip for high-speed wireless LAN application using OFDM," IEEE J. Solid-State Circuits, vol. 39, no. 3, pp. 484-493, 2004. (`references/maharatna2004_64pt_fft_chip.pdf`)
4. Nangate Inc., "Nangate 45nm Open Cell Library (NangateOpenCellLibrary_typical.lib), for FreePDK45," 2011. Distributed with The OpenROAD Project, OpenROAD-flow-scripts, flow/platforms/nangate45/lib.
