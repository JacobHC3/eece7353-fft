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
- `cmult_w16`, `cmult_w64`: moved the output register declarations and the clocked `always` block below the rounding and saturation logic so every signal is declared before it is used. Genus flagged these as used before declaration. No logic changed; Verilator lint is clean and the multiplier and top level testbenches still pass.

## Synthesis

### 2026-11-19 (Jacob)

#### Changes
- Added `syn/genus.tcl` (Genus synthesis script) and `syn/fft64_top.sdc` (timing constraints).
- First synthesis of `fft64_top` with the OSU FreePDK45 `gscl45nm` library: timing met at 5 ns (200 MHz) with +93 ps slack and no violating paths.
- 26,870 cells (4,582 flip-flops), 99,773 um^2 cell area. Flip-flops are 36.6% of the area.
- Power reported as 23.5 mW using Genus default switching activity, so treat it as a rough estimate.
- Critical path runs through the x16 twiddle multiplier: a high fanout select from `in_idx_r` (167 loads) followed by a ripple carry adder chain.

#### Decisions
- Constraints: 5 ns clock, 0.1 ns clock uncertainty, 0.5 ns input and output delay.
- Cell area is about 2.7x the proposal estimate, which used Nangate cells. The OSU library has 31 cells and no compound adder cells. At 70% utilization the core is about 378 um square, inside the 200 to 500 um budget.
- The 93 ps margin is pre-layout with ideal clock and no wire delay. If timing fails after place and route, buffer or pipeline the x16 twiddle select first.
