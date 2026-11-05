`include "fft_defs.vh"

module reorder_buf (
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

    // TODO: FFT_SIZE x 2*DATA_W memory; write each sample at bit_reverse(in_idx).
    // TODO: read in natural order one frame behind (ping-pong or read-before-write), out_idx = bin number.
    // TODO: hold out_en low until the first full frame is stored.

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, clk, rst_n, in_en, in_re, in_im, in_idx};

endmodule
