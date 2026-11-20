# Testbench Results

Run 2026-11-19 on commit `f96efac` (branch `Jacob_Push_1`), iverilog via `make sim TB=<name>`. All 11 testbenches pass.

The waveform dumps (`sim/<name>.vcd`), console logs (`sim/<name>.log`) and the fft64_func spectrum (`sim/fft64_func_spectrum.csv` and `.txt`) from this run are in `sim/`. To view a waveform, download the .vcd and open it in GTKWave, or from a clone (Ubuntu):

```bash
cd ~/dev/eece7353-fft && make waves TB=<name>
```

| Testbench | Result |
|---|---|
| tb_fft_ctrl | TEST PASSED: 500 clocks, 2 wraps past 127 |
| tb_delay_line | TEST PASSED: DEPTH=4, 24 samples |
| tb_in_deser | TEST PASSED: 150 samples, index wrapped past 63 |
| tb_bf1 | TEST PASSED: 320 samples into each stage |
| tb_bf2 | TEST PASSED: 320 samples into each stage |
| tb_cmult_w16 | TEST PASSED: 1024 products |
| tb_cmult_w64 | TEST PASSED: ROM 64 entries, 1024 products |
| tb_out_ser | TEST PASSED: 150 samples, 300 words |
| tb_reorder_buf | TEST PASSED: 6 frames in, 5 frames out in natural order |
| tb_fft64_top | TEST PASSED: 6 frames within 4 LSB of DFT/64 |
| tb_fft64_func | TEST PASSED: 6 realistic frames within 4 LSB of DFT/64 |

## fft_ctrl

"500 clocks, 2 wraps past 127": the counter counts input words (2 per sample), so a 64-sample frame is 128 words and `count` must go 127 to 0. Two wraps prove it rolls over on its own.

Waveform: `in_valid` and `count` (decimal). `count` stays flat on every clock where `in_valid` is low. Near 2.02 us, `rst_n` drops for two clocks and `count` returns to 0.

## delay_line

"DEPTH=4, 24 samples": `din` counts 1, 2, 3 and so on, and `dout` shows the same sequence 4 enabled clocks later.

Waveform: `dout` lags `din` by 4 enabled clocks. Wherever `en` is low, `dout` holds its value instead of shifting.

## in_deser

"150 samples, index wrapped past 63": each sample is sent as a real word `1000+s` and an imaginary word `8000+s`. Every sample arrived paired correctly, even with idle clocks inserted between and inside samples. This works because `count` holds during gaps, so its LSB always marks real versus imaginary correctly.

Waveform: `out_en` is a one-clock pulse after each imaginary word. `out_re`/`out_im` (hex) step `1000`/`8000`, `1001`/`8001`, and so on, and `out_idx` wraps 63 to 0.

## bf1 and bf2

| Module | DELAY | Outputs | Errors |
|---|---|---|---|
| bf1 | 32 | 288 | 0 |
| bf1 | 8 | 312 | 0 |
| bf1 | 2 | 318 | 0 |
| bf2 | 16 | 304 | 0 |
| bf2 | 4 | 316 | 0 |
| bf2 | 1 | 319 | 0 |

Each output count is exactly 320 minus DELAY. That proves the butterfly runs DELAY samples behind its input and drops nothing; the last DELAY results are still in the delay line when input stops. Zero errors means every output equals the halved sum or difference, including the full-scale frame, which would wrap around without the 17th bit.

bf2 also passes its -j rotation cases, including -32768. Negating -32768 needs a 17th bit, so this checks that the rotation does not wrap.

Waveform: expand `tb_bf1.stage[0].dut`. `out_en` stays low for the first 32 samples, then follows `in_en`, and `out_idx` counts up without gaps.

## cmult_w16

"Exponent use: e0=448 e1=64 e2=128 e3=128 e4=64 e6=128 e9=64": a 16-point radix-2^2 multiplier only uses the exponents {0, 1, 2, 3, 4, 6, 9}, and all seven were exercised. e0 is 448 = 7/16 of 1024, because 7 of every 16 positions use W^0. With 1024 products and zero errors, every twiddle was checked with rounding and saturation.

Waveform: `out_en` lags `in_en` by 2 clocks (10 ns). The testbench flags any other delay.

## cmult_w64

"ROM 64 entries, 1024 products": all 64 ROM addresses were checked directly against cos/sin, then all products were checked the same way as in cmult_w16.

## out_ser

"150 samples, 300 words": exactly two words per input means nothing was dropped or duplicated.

Waveform: `out_valid` is high for two consecutive clocks per `in_en`. `out_data` shows `1000+s` then `8000+s`, and `out_sof` pulses only on the real word of samples 0, 64 and 128. The junk values (`abcd`/`dcba`) on the inputs while `in_en` is low never appear on the output.

## reorder_buf

"6 frames in, 5 frames out in natural order": the buffer holds one frame while it receives the next, so frame 0 produces no output and five full frames come out one frame late.

Waveform: view `in_re` and `out_re` in hex. Bits 7:0 of `in_re` follow bit-reversed order (0, 32, 16, 48, ...), while bits 7:0 of `out_re` count 00 to 3F. The top byte is the frame number, so frame f comes out while frame f+1 goes in.

## fft64_top (full chip)

Each frame is checked against a direct DFT divided by 64 (the chip's 1/64 scaling).

| Frame | Input | Result | Why it matters |
|---|---|---|---|
| 0 | Impulse | 0.00 LSB error | Flat spectrum of 256 in every bin, so all 64 bins are routed correctly |
| 1 | DC | 0.00 LSB | All energy lands in bin 0 |
| 2 | Tone at bin 5 | 16383 vs 16383.9 | Single peak in the right bin |
| 3 | Real cosine at bin 13 | 8192 in bins 13 and 51 | Matches the mirror-image pair a real input should produce |
| 4 | Alternating +/-, the highest frequency | Bin 32 | Highest bin works |
| 5 | Random full scale | 2.91 LSB, 70 dB SNR | Worst case is still under the 4 LSB limit |

An SNR of about 70 dB is what 16-bit data rounded at each of six stages should give. Frames 0 and 1 are exact because their values never need rounding. The input had an idle clock after every eleventh word, so this also proves the whole pipeline stalls cleanly.

Waveform: add `out_bin` and `out_mag`, and set `out_mag` to Data Format > Analog > Step. Each frame draws its spectrum: flat for frame 0, then single spikes at bins 0, 5, 13 and 51, and 32.

## fft64_func (realistic signals)

The sample rate is 100 MS/s, so each bin is 1.5625 MHz wide.

| Frame | Signal | Result |
|---|---|---|
| 0 | Two tones + noise | -6.0 dBFS at bin 6 and -18.0 dBFS at bin 52 (-18.75 MHz), so negative frequencies work |
| 1 | -3 dBFS real cosine | Two bins at -9.0 dBFS each, the expected -6 dB split |
| 2 | Off-bin tone, no window | Energy leaks into every bin |
| 3 | Off-bin tone, Hann window | Far-bin leakage cut by about 40 dB or more (below) |
| 4 | -6 dBFS + -46 dBFS tones | Weak tone reads exactly -46.0, so at least 40 dB of dynamic range |
| 5 | -0.5 dBFS tone | Next-largest bin at -87 dBFS, so no internal overflow at high level |

Far-bin levels from `sim/fft64_func_spectrum.csv`:

| Bin | No window (dBFS) | Hann (dBFS) |
|---|---|---|
| 20 | -35.2 | -80.8 |
| 30 | -40.4 | -100 (empty) |
| 50 | -41.5 | -100 (empty) |

The leakage cut is what the window should do, so the chip shows real spectral behavior and does not just match the DFT. `sim/fft64_func_spectrum.txt` has per-frame bar charts.

Waveform: set both `in_sample_re` and `out_dbfs` to Analog > Step to see the time-domain input next to its spectrum.
