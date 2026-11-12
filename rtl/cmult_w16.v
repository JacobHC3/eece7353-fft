`include "fft_defs.vh"

module cmult_w16 (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       in_en,
    input  wire signed [`DATA_W-1:0]  in_re,
    input  wire signed [`DATA_W-1:0]  in_im,
    input  wire        [`INDEX_W-1:0] in_idx,
    output wire                       out_en,
    output wire signed [`DATA_W-1:0]  out_re,
    output wire signed [`DATA_W-1:0]  out_im,
    output wire        [`INDEX_W-1:0] out_idx
);

    // TODO: decode the W16 exponent from in_idx.
    // TODO: trivial rotations (1, -j) by swap/negate; cos(pi/8), sin(pi/8), sqrt(2)/2 by shift-and-add constants.
    // TODO: round and saturate to Q1.15; record the pipeline latency in SPEC.md.

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, clk, rst_n, in_en, in_re, in_im, in_idx};

endmodule
