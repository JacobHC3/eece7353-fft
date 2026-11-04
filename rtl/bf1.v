`include "fft_defs.vh"

module bf1 #(
    parameter DELAY = 32
) (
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

    localparam SEL_BIT = $clog2(DELAY);

    wire                      sel = in_idx[SEL_BIT];
    wire signed [`DATA_W-1:0] dl_in_re;
    wire signed [`DATA_W-1:0] dl_in_im;
    wire signed [`DATA_W-1:0] fb_re;
    wire signed [`DATA_W-1:0] fb_im;

    delay_line #(
        .DEPTH (DELAY),
        .WIDTH (2*`DATA_W)
    ) u_delay (
        .clk   (clk),
        .rst_n (rst_n),
        .en    (in_en),
        .din   ({dl_in_re, dl_in_im}),
        .dout  ({fb_re, fb_im})
    );

    // TODO: sel = 0: input goes into the delay line, stage outputs the feedback sample.
    // TODO: sel = 1: delay line takes (fb - in + 1) >>> 1, stage outputs (fb + in + 1) >>> 1.
    // TODO: register the outputs; out_idx travels with the data.

    assign dl_in_re = {`DATA_W{1'b0}};
    assign dl_in_im = {`DATA_W{1'b0}};

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, in_re, in_im, in_idx, sel, fb_re, fb_im};

endmodule
