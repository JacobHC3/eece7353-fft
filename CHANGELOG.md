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
- Delay line, fft control, input deserializer, output serializer, and the first + second butterfly module code added.
- Corresponding test benches added for control, in deser, and delay line and their functionality was verified.
- Python fft model code removed.

### Decisions
- Twiddle factors to be generated outside of utilizing a python model to keep everything in verilog. Method TBD.

## 2026-11-12 (Jacob)

### Changes
- Wrote the rest of the verlilog blocks awaiting full testbenches. 
- Developed verilog based twiddle factor generation for the x64 twiddle factor multiplication, avoiding the use of a python based fft model for deriving the factor values.
