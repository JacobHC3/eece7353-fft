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

    // Pipeline registers for input and output data
    reg                       in_en_r;
    reg signed [`DATA_W-1:0]  in_re_r;
    reg signed [`DATA_W-1:0]  in_im_r;
    reg        [`INDEX_W-1:0] in_idx_r;
    reg                       out_en_r;
    reg signed [`DATA_W-1:0]  out_re_r;
    reg signed [`DATA_W-1:0]  out_im_r;
    reg        [`INDEX_W-1:0] out_idx_r;

    // Fetch twiddle factors
    twiddle_rom_w64 u_rom (
        .addr  (in_idx_r),
        .tw_re (tw_re),
        .tw_im (tw_im)
    );

    always @(posedge clk) begin
        if (!rst_n) begin
            in_en_r  <= 1'b0;
            in_re_r  <= {`DATA_W{1'b0}};
            in_im_r  <= {`DATA_W{1'b0}};
            in_idx_r <= {`INDEX_W{1'b0}};
            out_en_r  <= 1'b0;
            out_re_r  <= {`DATA_W{1'b0}};
            out_im_r  <= {`DATA_W{1'b0}};
            out_idx_r <= {`INDEX_W{1'b0}};
        end else begin
            // Input pipeline stage
            in_en_r <= in_en;
            if (in_en) begin
                in_re_r  <= in_re;
                in_im_r  <= in_im;
                in_idx_r <= in_idx;
            end
            // Output pipeline stage
            out_en_r <= in_en_r;
            if (in_en_r) begin
                out_re_r <= rounded_re_sat;
                out_im_r <= rounded_im_sat;
                out_idx_r <= in_idx_r;
            end
        end
    end

    // Calculate products of complex multiplication
    wire signed [31:0] prod_rr = in_re_r * tw_re;
    wire signed [31:0] prod_ii = in_im_r * tw_im;
    wire signed [31:0] prod_ri = in_re_r * tw_im;
    wire signed [31:0] prod_ir = in_im_r * tw_re;

    // Sum products to calculate complex multiplication results
    wire signed [32:0] sum_re = prod_rr - prod_ii;
    wire signed [32:0] sum_im = prod_ri + prod_ir;

    // Round and saturate complex multiplication results
    wire signed [32:0] rounded_re = sum_re + 33'sd16384;
    wire signed [32:0] rounded_im = sum_im + 33'sd16384;
    wire overflow_re = (rounded_re[32:30] != 3'b000) && (rounded_re[32:30] != 3'b111);
    wire overflow_im = (rounded_im[32:30] != 3'b000) && (rounded_im[32:30] != 3'b111);
    wire signed [`DATA_W-1:0] rounded_re_sat =
        overflow_re ? (rounded_re[32] ? 16'sh8000 : 16'sh7fff) : rounded_re[30:15];
    wire signed [`DATA_W-1:0] rounded_im_sat =
        overflow_im ? (rounded_im[32] ? 16'sh8000 : 16'sh7fff) : rounded_im[30:15];
    wire unused_round_lsbs = &{1'b0, rounded_re[14:0], rounded_im[14:0]};
    
    // Assign output signals
    assign out_re = out_re_r;
    assign out_im = out_im_r;
    assign out_idx = out_idx_r;
    assign out_en = out_en_r;
   

endmodule
