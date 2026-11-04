`include "fft_defs.vh"

module out_ser (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       in_en,
    input  wire signed [`DATA_W-1:0]  in_re,
    input  wire signed [`DATA_W-1:0]  in_im,
    input  wire        [`INDEX_W-1:0] in_idx,
    output wire                       out_valid,
    output wire        [`DATA_W-1:0]  out_data,
    output wire                       out_sof
);

    // TODO: on in_en drive in_re, hold in_im for the next cycle; out_valid high on both words.
    // TODO: out_sof high on the real word of bin 0 (in_idx == 0).

    assign out_valid = 1'b0;
    assign out_data  = {`DATA_W{1'b0}};
    assign out_sof   = 1'b0;

    wire unused_inputs = &{1'b0, clk, rst_n, in_en, in_re, in_im, in_idx};

endmodule
