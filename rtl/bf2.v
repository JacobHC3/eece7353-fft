`include "fft_defs.vh"

module bf2 #(
    parameter DELAY = 16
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

    wire                      sel     = in_idx[SEL_BIT];
    wire                      rot_bit = in_idx[SEL_BIT+1];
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

    // TODO: same store/combine split on sel as bf1.
    // TODO: when the -j rotation applies (decoded from sel and rot_bit, [VERIFY: condition against He & Torkelson 1998]),
    //       swap re/im and fold the sign into the add/subtract instead of negating separately.
    // TODO: register the outputs; out_idx travels with the data.

    assign dl_in_re = {`DATA_W{1'b0}};
    assign dl_in_im = {`DATA_W{1'b0}};

    assign out_en  = 1'b0;
    assign out_re  = {`DATA_W{1'b0}};
    assign out_im  = {`DATA_W{1'b0}};
    assign out_idx = {`INDEX_W{1'b0}};

    wire unused_inputs = &{1'b0, in_re, in_im, in_idx, sel, rot_bit, fb_re, fb_im};

endmodule
