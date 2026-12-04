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

    localparam WORD_W = `DATA_W * 2;

    reg                       out_en_r;
    reg signed [`DATA_W-1:0]  out_re_r;
    reg signed [`DATA_W-1:0]  out_im_r;
    reg        [`INDEX_W-1:0] out_idx_r;

    wire [`INDEX_W-1:0] idx_rev = {in_idx[0], in_idx[1], in_idx[2], in_idx[3], in_idx[4], in_idx[5]};

    reg addr_natural;
    reg frame_ready;

    wire [`INDEX_W-1:0] addr = addr_natural ? in_idx : idx_rev;

    wire [WORD_W*`FFT_SIZE-1:0] rows;

    genvar row_i;
    generate
        for (row_i = 0; row_i < `FFT_SIZE; row_i = row_i + 1) begin : row
            wire             row_clk;
            reg [WORD_W-1:0] data;

            clk_gate u_cg (
                .clk  (clk),
                .en   (in_en && (addr == row_i)),
                .gclk (row_clk)
            );

            always @(posedge row_clk)
                data <= {in_re, in_im};

            assign rows[row_i*WORD_W +: WORD_W] = data;
        end
    endgenerate

    wire [WORD_W-1:0] read_word = rows[addr*WORD_W +: WORD_W];

    always @(posedge clk) begin
        if (!rst_n) begin
            addr_natural <= 1'b0;
            frame_ready  <= 1'b0;
            out_en_r     <= 1'b0;
            out_re_r     <= {`DATA_W{1'b0}};
            out_im_r     <= {`DATA_W{1'b0}};
            out_idx_r    <= {`INDEX_W{1'b0}};
        end else begin
            out_en_r <= 1'b0;
            if (in_en) begin
                {out_re_r, out_im_r} <= read_word;
                out_idx_r <= in_idx;
                out_en_r  <= frame_ready;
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
