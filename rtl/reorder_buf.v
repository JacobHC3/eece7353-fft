`include "fft_defs.vh"

module reorder_buf (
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

    reg                       out_en_r;
    reg signed [`DATA_W-1:0]  out_re_r;
    reg signed [`DATA_W-1:0]  out_im_r;
    reg        [`INDEX_W-1:0] out_idx_r;

    // Memory to store a frame's FFT samples in bit-reversed order.
    reg [(`DATA_W*2)-1:0] mem [`FFT_SIZE-1:0];
    
    // Bit-reversed index for writing to memory.
    wire [`INDEX_W-1:0] idx_rev = {in_idx[0], in_idx[1], in_idx[2], in_idx[3], in_idx[4], in_idx[5]};

    reg addr_natural;
    reg frame_ready;

    // Memory address for reading the previous frame.
    wire [`INDEX_W-1:0] addr = addr_natural ? in_idx : idx_rev;

    // Write each input sample to memory in bit-reversed order.
    always @(posedge clk) begin
        if (in_en)
            mem[addr] <= {in_re, in_im};
    end

    always @(posedge clk) begin
        if (!rst_n) begin
            addr_natural <= 1'b0;
            frame_ready  <= 1'b0;
            out_en_r     <= 1'b0;
            out_re_r     <= {`DATA_W{1'b0}};
            out_im_r     <= {`DATA_W{1'b0}};
            out_idx_r    <= {`INDEX_W{1'b0}};
        end else begin
            // Read the previous frame in natural order when a valid frame arrives.
            out_en_r <= 1'b0;
            if (in_en) begin
                // Read the previous frame, tag output with bin number, and mark it valid.
                {out_re_r, out_im_r} <= mem[addr];
                out_idx_r <= in_idx;
                out_en_r  <= frame_ready;
                // Swap the address pattern at the end of a frame (6'd63) and mark it ready for the next frame.
                if (in_idx == {`INDEX_W{1'b1}}) begin
                    addr_natural <= ~addr_natural;
                    frame_ready  <= 1'b1;
                end
            end
        end
    end

    assign out_en  = out_en_r;
    assign out_re  = out_re_r;
    assign out_im  = out_im_r;
    assign out_idx = out_idx_r;


endmodule
