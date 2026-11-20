`include "fft_defs.vh"

module bf1 
    #(parameter DELAY = 32) 
    (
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
    // Bit index used to determine sel value from in_idx (half 2*DELAY index).
    localparam SEL_BIT = $clog2(DELAY);
    // Equalize delay index to be 6-bits instead of 32-bits.
    localparam [`INDEX_W-1:0] DELAY_IDX = DELAY[`INDEX_W-1:0];

    // Value of the bit position of the half 2*DELAY index
    wire                      sel = in_idx[SEL_BIT];
    
    wire signed [`DATA_W-1:0] dl_in_re;
    wire signed [`DATA_W-1:0] dl_in_im;
    wire signed [`DATA_W-1:0] fb_re;
    wire signed [`DATA_W-1:0] fb_im;
    

    // Calculate the sum and difference of the input and feedback values to 17 bits so carry isnt lost.
    wire signed [`DATA_W:0] sum_re  = fb_re + in_re;
    wire signed [`DATA_W:0] sum_im  = fb_im + in_im ;
    wire signed [`DATA_W:0] diff_re = fb_re - in_re;
    wire signed [`DATA_W:0] diff_im = fb_im - in_im;
    wire unused_lsbs = &{1'b0, sum_re[0], sum_im[0], diff_re[0], diff_im[0]};
    
    // Delay line for the butterfly operation inputs concatenated real and imaginary parts.
    delay_line #(
        .DEPTH (DELAY),
        .WIDTH (2*`DATA_W)
    ) delay (
        .clk   (clk),
        .rst_n (rst_n),
        .en    (in_en),
        .din   ({dl_in_re, dl_in_im}),
        .dout  ({fb_re, fb_im})
    );

    // Mux implementation to take in the difference or input values depending on the point in the index.
    // Dropping bit 0 of difference divides by 2.
    // Differences are stored to be outputted later.
    assign dl_in_re = sel ? diff_re[`DATA_W:1] : in_re;
    assign dl_in_im = sel ? diff_im[`DATA_W:1] : in_im;

    reg                       primed;
    reg                       out_en_r;
    reg signed [`DATA_W-1:0]  out_re_r;
    reg signed [`DATA_W-1:0]  out_im_r;
    reg        [`INDEX_W-1:0] out_idx_r;

    always @(posedge clk) begin
        if (!rst_n) begin
            primed    <= 1'b0;
            out_en_r  <= 1'b0;
            out_re_r  <= {`DATA_W{1'b0}};
            out_im_r  <= {`DATA_W{1'b0}};
            out_idx_r <= {`INDEX_W{1'b0}};
        end else begin 
            out_en_r <= 1'b0;
            if (in_en) begin
                if (sel) begin
                    primed <= 1'b1;
                end 
                // Ensures no output for the first DELAY samples after a reset.
                // Sums are always valid but differences are outputted when sel isnt 1.
                out_en_r  <= sel | primed;
                // Dropping bit 0 of sum divides by 2.
                // Sums are outputted first then differences DELAY samples apart.
                out_re_r  <= sel ? sum_re[`DATA_W:1] : fb_re;
                out_im_r  <= sel ? sum_im[`DATA_W:1] : fb_im;
                // The output stream runs DELAY samples behind the input.
                out_idx_r <= in_idx - DELAY_IDX;
            end
        end
    end

    assign out_en  = out_en_r;
    assign out_re  = out_re_r;
    assign out_im  = out_im_r;
    assign out_idx = out_idx_r;

endmodule
