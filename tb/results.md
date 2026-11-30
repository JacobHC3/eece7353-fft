# Testbench Results

RTL testbenches run with iverilog (`make sim TB=<tb>`). Logs are in `sim/tb_*.log`. Gate-level and post-route results are in `syn/results.md` and `pnr/results.md`.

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

## fft_ctrl

A frame is 128 words (2 per sample), so `count` runs 127 to 0. Two wraps show it rolls over. `count` holds while `in_valid` is low and returns to 0 on reset.

## delay_line

`dout` repeats `din` 4 enabled clocks later and holds while `en` is low.

## in_deser

Each sample is sent as real word `1000+s` and imaginary word `8000+s`. Every sample arrived correctly paired, including with idle clocks between and inside samples.

## bf1 and bf2

| Module | DELAY | Outputs | Errors |
|---|---|---|---|
| bf1 | 32 | 288 | 0 |
| bf1 | 8 | 312 | 0 |
| bf1 | 2 | 318 | 0 |
| bf2 | 16 | 304 | 0 |
| bf2 | 4 | 316 | 0 |
| bf2 | 1 | 319 | 0 |

Each output count is 320 minus DELAY, so nothing is dropped. The full-scale frame and the bf2 -j rotation of -32768 both pass, which checks the 17th bit.

## cmult_w16

All seven exponents a 16-point radix-2^2 stage uses (0, 1, 2, 3, 4, 6, 9) were exercised. Output lags input by 2 clocks.

## cmult_w64

All 64 ROM entries checked against cos/sin, then 1024 products.

## out_ser

Two output words per input sample. `out_sof` pulses only on the real word of samples 0, 64 and 128.

## reorder_buf

The buffer holds one frame while it receives the next, so 6 frames in give 5 frames out, in natural order, one frame late.

## fft64_top

Each frame is checked against a direct DFT divided by 64.

| Frame | Input | Max error (LSB) | SNR (dB) |
|---|---|---|---|
| 0 | Impulse | 0.00 | 156.2 |
| 1 | DC | 0.00 | 168.3 |
| 2 | Complex tone, bin 5 | 1.37 | 73.7 |
| 3 | Real cosine, bin 13 | 1.42 | 68.3 |
| 4 | Nyquist | 1.00 | 84.3 |
| 5 | Random full scale | 2.91 | 70.3 |

The input has an idle clock after every eleventh word, so this also checks pipeline stalls. The same test passes in Xcelium 26.03 (`sim/xcelium_rtl.log`) with identical numbers.
