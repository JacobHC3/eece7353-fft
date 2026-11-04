`include "fft_defs.vh"

module in_deser (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       in_valid,
    input  wire        [`DATA_W-1:0]  in_data,
    input  wire        [`CNT_W-1:0]   cnt,
    output wire                       out_en,
    output wire signed [`DATA_W-1:0]  out_re,
    output wire signed [`DATA_W-1:0]  out_im,
    output wire        [`INDEX_W-1:0] out_idx
);

    // TODO: on phase 0 latch in_data as the real word.
    // TODO: on phase 1 present {re, in_data} as one sample, pulse out_en, out_idx = cnt[CNT_W-1:1].

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, clk, rst_n, in_valid, in_data, cnt};

endmodule
