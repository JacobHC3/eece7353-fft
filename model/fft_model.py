"""Reference model and test-vector generator for the 64-point R2^2 SDF FFT.

Vector files hold one complex sample per line as 8 hex digits {re[15:0], im[15:0]},
two's complement Q1.15. Bit-exact stage functions are stubs to be written to
match the RTL exactly (same rounding, saturation, and twiddle values).
"""

import argparse
from pathlib import Path

import numpy as np

FFT_SIZE = 64
Q15_SCALE = 1 << 15
Q15_MAX = Q15_SCALE - 1
Q15_MIN = -Q15_SCALE


def float_to_q15(values):
    return np.clip(np.round(np.asarray(values) * Q15_SCALE), Q15_MIN, Q15_MAX).astype(np.int64)


def q15_to_float(values):
    return np.asarray(values, dtype=np.float64) / Q15_SCALE


def saturate_q15(values):
    return np.clip(values, Q15_MIN, Q15_MAX)


def round_shift(values, shift_bits):
    """Arithmetic right shift with round-half-up: (x + 2^(s-1)) >> s."""
    return (np.asarray(values, dtype=np.int64) + (1 << (shift_bits - 1))) >> shift_bits


def twiddle_q15(exponent, size=FFT_SIZE):
    """W_size^exponent = exp(-j*2*pi*exponent/size) as Q1.15 (re, im)."""
    angle = -2.0 * np.pi * np.asarray(exponent) / size
    return float_to_q15(np.cos(angle)), float_to_q15(np.sin(angle))


def reference_fft_scaled(frame_re, frame_im):
    """Float FFT divided by FFT_SIZE, natural bin order. Used for SNR, not for bit-exact checks."""
    spectrum = np.fft.fft(q15_to_float(frame_re) + 1j * q15_to_float(frame_im)) / FFT_SIZE
    return spectrum.real, spectrum.imag


# Bit-exact model: one function per hardware block, same order as the RTL chain.

def bf1_stage(stream_re, stream_im, delay):
    raise NotImplementedError


def bf2_stage(stream_re, stream_im, delay):
    raise NotImplementedError


def twiddle_w64_stage(stream_re, stream_im):
    raise NotImplementedError


def twiddle_w16_stage(stream_re, stream_im):
    raise NotImplementedError


def reorder_stage(stream_re, stream_im):
    raise NotImplementedError


def fft64_bit_exact(stream_re, stream_im):
    raise NotImplementedError


# Test-vector generators. Each returns (re, im) int arrays of length frame_count * FFT_SIZE.

def vec_impulse(frame_count=1, amplitude=0.5):
    re = np.zeros(frame_count * FFT_SIZE, dtype=np.int64)
    re[::FFT_SIZE] = float_to_q15(amplitude)
    return re, np.zeros_like(re)


def vec_dc(frame_count=1, amplitude=0.5):
    re = np.full(frame_count * FFT_SIZE, float_to_q15(amplitude), dtype=np.int64)
    return re, np.zeros_like(re)


def vec_tone(bin_index, frame_count=1, amplitude=0.5):
    sample_index = np.arange(frame_count * FFT_SIZE)
    phase = 2.0 * np.pi * bin_index * sample_index / FFT_SIZE
    return float_to_q15(amplitude * np.cos(phase)), float_to_q15(amplitude * np.sin(phase))


def vec_random(frame_count=4, seed=7353):
    rng = np.random.default_rng(seed)
    shape = frame_count * FFT_SIZE
    return rng.integers(Q15_MIN, Q15_MAX + 1, shape), rng.integers(Q15_MIN, Q15_MAX + 1, shape)


def vec_full_scale_corners(frame_count=1):
    corners = np.array([[Q15_MAX, Q15_MAX], [Q15_MIN, Q15_MIN], [Q15_MAX, Q15_MIN], [Q15_MIN, Q15_MAX]])
    pattern = np.resize(corners, (frame_count * FFT_SIZE, 2))
    return pattern[:, 0].astype(np.int64), pattern[:, 1].astype(np.int64)


def write_hex(path, stream_re, stream_im):
    with open(path, "w") as hex_file:
        for re, im in zip(stream_re, stream_im):
            hex_file.write(f"{int(re) & 0xFFFF:04x}{int(im) & 0xFFFF:04x}\n")


def main():
    parser = argparse.ArgumentParser(description=__doc__.splitlines()[0])
    parser.add_argument("--out", type=Path, default=Path("vectors"))
    args = parser.parse_args()
    args.out.mkdir(parents=True, exist_ok=True)

    test_cases = {
        "impulse": vec_impulse(),
        "dc": vec_dc(),
        "tone_bin5": vec_tone(5),
        "random": vec_random(),
        "corners": vec_full_scale_corners(),
    }
    for name, (stream_re, stream_im) in test_cases.items():
        write_hex(args.out / f"{name}_in.hex", stream_re, stream_im)
        try:
            exp_re, exp_im = fft64_bit_exact(stream_re, stream_im)
        except NotImplementedError:
            print(f"{name}: wrote input only (fft64_bit_exact not implemented)")
            continue
        write_hex(args.out / f"{name}_exp.hex", exp_re, exp_im)
        print(f"{name}: wrote input and expected")


if __name__ == "__main__":
    main()
