`include "fft_defs.vh"

module cmult_w64 (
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

    wire signed [`DATA_W-1:0] tw_re;
    wire signed [`DATA_W-1:0] tw_im;

    twiddle_rom_w64 u_rom (
        .addr  (in_idx),
        .tw_re (tw_re),
        .tw_im (tw_im)
    );

    // TODO: out = in * tw: re = in_re*tw_re - in_im*tw_im, im = in_re*tw_im + in_im*tw_re.
    // TODO: round the 32-bit products back to Q1.15 and saturate; record the pipeline latency in SPEC.md.

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, clk, rst_n, in_en, in_re, in_im, tw_re, tw_im};

endmodule
