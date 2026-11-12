`include "fft_defs.vh"

module out_ser (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       in_en,
    input  wire signed [`DATA_W-1:0]  in_re,
    input  wire signed [`DATA_W-1:0]  in_im,
    input  wire        [`INDEX_W-1:0] in_idx,
    output reg                       out_valid,
    output reg        [`DATA_W-1:0]  out_data,
    output reg                       out_sof
);
    
    reg im_held;
    reg [`DATA_W-1:0] out_im;

    always @(posedge clk) begin
        if (!rst_n) begin
            out_valid <= 1'b0;
            out_data <= {`DATA_W{1'b0}};
            out_sof <= 1'b0;
            im_held <= 1'b0;
            out_im <= {`DATA_W{1'b0}};
        end else begin
            out_valid <= 1'b0;
            im_held <= 1'b0;
            out_sof <= 1'b0;
            // On in_en, output the real part and hold the imaginary part for the next cycle.
            if (in_en) begin
                out_sof <= (in_idx == {`INDEX_W{1'b0}});
                out_valid <= 1'b1;
                out_data <= in_re;
                out_im <= in_im;
                im_held <= 1'b1;
            end else if (im_held) begin
                out_valid <= 1'b1;
                out_data <= out_im;
            end
        end
    end

endmodule
