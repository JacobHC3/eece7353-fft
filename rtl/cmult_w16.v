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

    reg                       in_en_r;
    reg signed [`DATA_W-1:0]  in_re_r;
    reg signed [`DATA_W-1:0]  in_im_r;
    reg        [`INDEX_W-1:0] in_idx_r;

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
            in_en_r  <= in_en;
            in_re_r  <= in_re;
            in_im_r  <= in_im;
            in_idx_r <= in_idx;
            out_en_r  <= in_en_r;
            out_re_r  <= rounded_re_sat;
            out_im_r  <= rounded_im_sat;
            out_idx_r <= in_idx_r;
        end
    end

    // Only 7 expoments are possible in groups of 16.
    wire [3:0] exponent = in_idx_r[1:0] * {in_idx_r[2], in_idx_r[3]};

    wire signed [32:0] a_one = {{2{in_re_r[15]}}, in_re_r, 15'b0};
    wire signed [32:0] b_one = {{2{in_im_r[15]}}, in_im_r, 15'b0};
    wire signed [31:0] a_c = in_re_r * 16'sd30274;
    wire signed [31:0] a_s = in_re_r * 16'sd12540;
    wire signed [31:0] a_r = in_re_r * 16'sd23170;
    wire signed [31:0] b_c = in_im_r * 16'sd30274;
    wire signed [31:0] b_s = in_im_r * 16'sd12540;
    wire signed [31:0] b_r = in_im_r * 16'sd23170;

    reg signed [32:0] full_re;
    reg signed [32:0] full_im;
    wire signed [32:0] rounded_re = full_re + 33'sd16384;
    wire signed [32:0] rounded_im = full_im + 33'sd16384;
    wire overflow_re = (rounded_re[32:30] != 3'b000) && (rounded_re[32:30] != 3'b111);
    wire overflow_im = (rounded_im[32:30] != 3'b000) && (rounded_im[32:30] != 3'b111);
    wire signed [`DATA_W-1:0] rounded_re_sat =
        overflow_re ? (rounded_re[32] ? 16'sh8000 : 16'sh7fff) : rounded_re[30:15];
    wire signed [`DATA_W-1:0] rounded_im_sat =
        overflow_im ? (rounded_im[32] ? 16'sh8000 : 16'sh7fff) : rounded_im[30:15];
    wire unused_round_lsbs = &{1'b0, rounded_re[14:0], rounded_im[14:0]};

    always @(*) begin
    case (exponent)
        4'd0:    begin full_re = a_one;            full_im = b_one;            end
        4'd1:    begin full_re = a_c + b_s;        full_im = b_c - a_s;        end
        4'd2:    begin full_re = a_r + b_r;        full_im = b_r - a_r;        end
        4'd3:    begin full_re = a_s + b_c;        full_im = b_s - a_c;        end
        4'd4:    begin full_re = b_one;            full_im = -a_one;           end
        4'd6:    begin full_re = b_r - a_r;        full_im = -a_r - b_r;       end
        4'd9:    begin full_re = -a_c - b_s;       full_im = a_s - b_c;        end
        
        default: begin full_re = a_one;            full_im = b_one;            end
    endcase
end
    
    reg signed [`DATA_W-1:0] out_re_r;
    reg signed [`DATA_W-1:0] out_im_r;
    reg                       out_en_r;
    reg        [`INDEX_W-1:0] out_idx_r;
    

    assign out_en  = out_en_r;
    assign out_re  = out_re_r;
    assign out_im  = out_im_r;
    assign out_idx = out_idx_r;

endmodule
