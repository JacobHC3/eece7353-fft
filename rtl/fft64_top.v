`include "fft_defs.vh"

module fft64_top (
    input  wire               clk,
    input  wire               rst_n,
    input  wire               in_valid,
    input  wire [`DATA_W-1:0] in_data,
    output wire               out_valid,
    output wire [`DATA_W-1:0] out_data,
    output wire               out_sof
);
// Top level module connection wires

    // FFT control.
    wire [`CNT_W-1:0] count;

    // Input deserializer.
    wire                      deser_en;
    wire signed [`DATA_W-1:0] deser_re,  deser_im;
    wire       [`INDEX_W-1:0] deser_idx;

    // FFT stage 1.
    wire                      st1_en;
    wire signed [`DATA_W-1:0] st1_re,    st1_im;
    wire       [`INDEX_W-1:0] st1_idx;

    // FFT stage 2.
    wire                      st2_en;
    wire signed [`DATA_W-1:0] st2_re,    st2_im;
    wire       [`INDEX_W-1:0] st2_idx;

    // Twiddle factor multiplication x64.
    wire                      tw64_en;
    wire signed [`DATA_W-1:0] tw64_re,   tw64_im;
    wire       [`INDEX_W-1:0] tw64_idx;

    // FFT stage 3.
    wire                      st3_en;
    wire signed [`DATA_W-1:0] st3_re,    st3_im;
    wire       [`INDEX_W-1:0] st3_idx;

    // FFT stage 4.
    wire                      st4_en;
    wire signed [`DATA_W-1:0] st4_re,    st4_im;
    wire       [`INDEX_W-1:0] st4_idx;

    // Twiddle factor multiplication x16.
    wire                      tw16_en;
    wire signed [`DATA_W-1:0] tw16_re,   tw16_im;
    wire       [`INDEX_W-1:0] tw16_idx;

    // FFT stage 5.
    wire                      st5_en;
    wire signed [`DATA_W-1:0] st5_re,    st5_im;
    wire       [`INDEX_W-1:0] st5_idx;

    // FFT stage 6.
    wire                      st6_en;
    wire signed [`DATA_W-1:0] st6_re,    st6_im;
    wire       [`INDEX_W-1:0] st6_idx;

    // Reorder buffer.
    wire                      reord_en;
    wire signed [`DATA_W-1:0] reord_re,  reord_im;
    wire       [`INDEX_W-1:0] reord_idx;

    // FFT control instantiation.
    fft_ctrl u_ctrl (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (in_valid),
        .count      (count)
    );

    // Input deserializer instantiation.
    in_deser u_deser (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (in_valid),
        .in_data  (in_data),
        .count      (count),
        .out_en   (deser_en),
        .out_re   (deser_re),
        .out_im   (deser_im),
        .out_idx  (deser_idx)
    );

    // FFT stage 1 instantiation.
    bf1 #(.DELAY(32)) u_st1 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (deser_en), .in_re  (deser_re), .in_im  (deser_im), .in_idx  (deser_idx),
        .out_en (st1_en),   .out_re (st1_re),   .out_im (st1_im),   .out_idx (st1_idx)
    );

    // FFT stage 2 instantiation.
    bf2 #(.DELAY(16)) u_st2 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st1_en), .in_re  (st1_re), .in_im  (st1_im), .in_idx  (st1_idx),
        .out_en (st2_en), .out_re (st2_re), .out_im (st2_im), .out_idx (st2_idx)
    );

    // Twiddle factor multiplication x64 instantiation.
    cmult_w64 u_tw64 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st2_en),  .in_re  (st2_re),  .in_im  (st2_im),  .in_idx  (st2_idx),
        .out_en (tw64_en), .out_re (tw64_re), .out_im (tw64_im), .out_idx (tw64_idx)
    );

    // FFT stage 3 instantiation.
    bf1 #(.DELAY(8)) u_st3 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (tw64_en), .in_re  (tw64_re), .in_im  (tw64_im), .in_idx  (tw64_idx),
        .out_en (st3_en),  .out_re (st3_re),  .out_im (st3_im),  .out_idx (st3_idx)
    );

    // FFT stage 4 instantiation.
    bf2 #(.DELAY(4)) u_st4 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st3_en), .in_re  (st3_re), .in_im  (st3_im), .in_idx  (st3_idx),
        .out_en (st4_en), .out_re (st4_re), .out_im (st4_im), .out_idx (st4_idx)
    );

    // Twiddle factor multiplication x16 instantiation.
    cmult_w16 u_tw16 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st4_en),  .in_re  (st4_re),  .in_im  (st4_im),  .in_idx  (st4_idx),
        .out_en (tw16_en), .out_re (tw16_re), .out_im (tw16_im), .out_idx (tw16_idx)
    );

    // FFT stage 5 instantiation.
    bf1 #(.DELAY(2)) u_st5 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (tw16_en), .in_re  (tw16_re), .in_im  (tw16_im), .in_idx  (tw16_idx),
        .out_en (st5_en),  .out_re (st5_re),  .out_im (st5_im),  .out_idx (st5_idx)
    );

    // FFT stage 6 instantiation.
    bf2 #(.DELAY(1)) u_st6 (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st5_en), .in_re  (st5_re), .in_im  (st5_im), .in_idx  (st5_idx),
        .out_en (st6_en), .out_re (st6_re), .out_im (st6_im), .out_idx (st6_idx)
    );

    // Reorder buffer instantiation.
    reorder_buf u_reorder (
        .clk (clk), .rst_n (rst_n),
        .in_en  (st6_en),   .in_re  (st6_re),   .in_im  (st6_im),   .in_idx  (st6_idx),
        .out_en (reord_en), .out_re (reord_re), .out_im (reord_im), .out_idx (reord_idx)
    );

    // Output serializer instantiation.
    out_ser u_ser (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_en     (reord_en),
        .in_re     (reord_re),
        .in_im     (reord_im),
        .in_idx    (reord_idx),
        .out_valid (out_valid),
        .out_data  (out_data),
        .out_sof   (out_sof)
    );

endmodule
