`include "fft_defs.vh"

// count[0] is the word phase (0 = real, 1 = imag); count[CNT_W-1:1] is the sample index in the frame.
module fft_ctrl (
    input  wire              clk,
    input  wire              rst_n,
    input  wire              in_valid,
    output reg [`CNT_W-1:0] count
);

    always @(posedge clk) begin
        if (!rst_n) begin
            count <= {`CNT_W{1'b0}};
        end else if (in_valid) begin
            count <= count + 1'b1;
        end      
    end

endmodule
