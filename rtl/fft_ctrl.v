`include "fft_defs.vh"

// cnt[0] is the word phase (0 = real, 1 = imag); cnt[CNT_W-1:1] is the sample index in the frame.
module fft_ctrl (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              in_valid,
    output wire [`CNT_W-1:0] cnt
);

    // TODO: count up on every cycle in_valid is high, wrap at 2*FFT_SIZE, clear on reset.

    assign cnt = {`CNT_W{1'b0}};

    wire unused_inputs = &{1'b0, clk, rst_n, in_valid};

endmodule
