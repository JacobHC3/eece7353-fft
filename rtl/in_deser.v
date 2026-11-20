`include "fft_defs.vh"

module in_deser (
    input  wire                       clk,
    input  wire                       rst_n,
    input  wire                       in_valid,
    input  wire        [`DATA_W-1:0]  in_data,
    input  wire        [`CNT_W-1:0]   count,
    output reg                       out_en,
    output reg  [`DATA_W-1:0]  out_re,
    output reg  [`DATA_W-1:0]  out_im,
    output reg        [`INDEX_W-1:0] out_idx
);

    always @(posedge clk) begin
        if (!rst_n) begin
            out_en <= 1'b0;
            out_re <= {`DATA_W{1'b0}};
            out_im <= {`DATA_W{1'b0}};
            out_idx <= {`INDEX_W{1'b0}};        
        end else begin
            out_en <= 1'b0;
            if (in_valid) begin
                // Select the real or imaginary component based on the count LSB and send to output register.
                if (count[0] == 1'b0) begin
                    out_re <= in_data;
                end else begin
                    out_im <= in_data;
                    out_idx <= count[`CNT_W-1:1];
                    out_en <= 1'b1;
                end
            end
        end
    end

endmodule
