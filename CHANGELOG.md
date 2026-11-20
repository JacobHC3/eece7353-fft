# Changelog

## 2026-10-21 (Jacob)

### Decisions
- Core runs at 200 MHz with one complex sample every 2 cycles (100 MS/s)
  to keep the 16-bit serial pins from the proposal. Counter grows to 7 bits.
- Butterfly scaling is `(a +/- b + 1) >>> 1` per stage; output is FFT/64.
- Twiddle multiplier outputs saturate; the x(-j) rotation is folded into
  BF II add/subtract so no standalone negation exists.
- The 6-bit sample index travels down the pipeline with the data.

## 2026-11-11 (Jacob)

### Changes
- Delay line, FFT control, input deserializer, output serializer, and the first + second butterfly module code added.
- Corresponding testbenches added for control, in deser, and delay line and their functionality was verified.
- Python FFT model code removed.

### Decisions
- Twiddle factors to be generated outside of utilizing a Python model to keep everything in Verilog. Method TBD.

## 2026-11-12 (Jacob)

### Changes
- Wrote the rest of the Verilog blocks awaiting full testbenches. 
- Developed Verilog based twiddle factor generation for the x64 twiddle factor multiplication, avoiding the use of a Python based FFT model for deriving the factor values.
- Added comprehensive testbenches for all remaining modules and a top level testbench for full functionality validation.
- Debugged several variable mismatches in previously committed code.

### Decisions
- Analyze pipelining around multiply blocks to ensure timing constraints are met.

## 2026-11-14 (Jacob)

### Changes
- Fixed variable mismatches between the in deserializer and the top module, also fixing their respective testbenches.

## 2026-11-19 (Jacob)

### Changes
- Used Claude to revise testbenches, ensuring full test coverage of each functional block.
- Renamed the control counter signal from `cnt` to `count` in `in_deser`, `fft64_top` and `tb_in_deser` to match the `fft_ctrl` port.
- Added `tb/results.md` summarizing what each testbench result confirms including simulation waveforms and logs.
- `cmult_w64`: moved the pipeline register declarations above the twiddle ROM instance. The ROM address used `in_idx_r` before it was declared, which iverilog flagged as an implicit wire. Simulation still passed but synthesis might reject it or build a 1-bit wire which would break twiddle addressing.
- `bf1`, `bf2`: renamed `empty_lsbs` to `unused_lsbs`. The signal exists only to mark the LSBs dropped by the halving step as intentionally unused so Verilator lint failed on it.
- Removed functional testbench as it didnt provide meaningful results outside of the existing testbenches.