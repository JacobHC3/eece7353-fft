`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests that the buffer outputs nothing during the first frame, then each frame one frame late in natural bin order.
module tb_reorder_buf;
    localparam FRAMES = 6;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_en = 1'b0;
    reg signed [`DATA_W-1:0]  in_re = {`DATA_W{1'b0}};
    reg signed [`DATA_W-1:0]  in_im = {`DATA_W{1'b0}};
    reg        [`INDEX_W-1:0] in_idx = {`INDEX_W{1'b0}};
    wire                      out_en;
    wire signed [`DATA_W-1:0] out_re;
    wire signed [`DATA_W-1:0] out_im;
    wire       [`INDEX_W-1:0] out_idx;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    reorder_buf dut (
        .clk     (clk),
        .rst_n   (rst_n),
        .in_en   (in_en),
        .in_re   (in_re),
        .in_im   (in_im),
        .in_idx  (in_idx),
        .out_en  (out_en),
        .out_re  (out_re),
        .out_im  (out_im),
        .out_idx (out_idx)
    );

    function [`INDEX_W-1:0] bit_reverse(input [`INDEX_W-1:0] value);
        integer bit_i;
        for (bit_i = 0; bit_i < `INDEX_W; bit_i = bit_i + 1)
            bit_reverse[bit_i] = value[`INDEX_W-1-bit_i];
    endfunction

    integer error_count = 0;
    integer out_count = 0;
    reg [7:0]          exp_frame;
    reg [`INDEX_W-1:0] exp_bin;

    // Each sample is tagged re = {frame, 00, bin} and im = ~re, so output n must carry frame n/64 and bin n%64.
    always @(negedge clk) begin
        if (out_en) begin
            exp_frame = out_count / `FFT_SIZE;
            exp_bin   = out_count % `FFT_SIZE;
            if (out_re !== {exp_frame, 2'b00, exp_bin} || out_im !== ~{exp_frame, 2'b00, exp_bin} ||
                out_idx !== exp_bin) begin
                error_count = error_count + 1;
                if (error_count <= 5)
                    $display("MISMATCH output %0d: got re=%h idx=%0d, expected frame %0d bin %0d",
                             out_count, out_re, out_idx, exp_frame, exp_bin);
            end
            out_count = out_count + 1;
        end
    end

    integer frame_i, pos_i;
    reg [`INDEX_W-1:0] bin;

    initial begin
        $dumpfile("sim/tb_reorder_buf.vcd");
        $dumpvars(0, tb_reorder_buf);

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // Send bins in bit-reversed order, the way the last butterfly stage produces them.
        for (frame_i = 0; frame_i < FRAMES; frame_i = frame_i + 1) begin
            for (pos_i = 0; pos_i < `FFT_SIZE; pos_i = pos_i + 1) begin
                bin = bit_reverse(pos_i[`INDEX_W-1:0]);
                @(negedge clk);
                in_en  = 1'b1;
                in_idx = pos_i[`INDEX_W-1:0];
                in_re  = {frame_i[7:0], 2'b00, bin};
                in_im  = ~{frame_i[7:0], 2'b00, bin};
                @(negedge clk);
                in_en  = 1'b0;
                if (pos_i % 9 == 5) @(negedge clk);
            end
            if (frame_i == 0 && out_count != 0) begin
                error_count = error_count + 1;
                $display("OUTPUT DURING FIRST FRAME: %0d outputs", out_count);
            end
        end
        repeat (4) @(negedge clk);

        if (out_count != (FRAMES - 1) * `FFT_SIZE) begin
            error_count = error_count + 1;
            $display("COUNT MISMATCH: expected %0d outputs, received %0d", (FRAMES - 1) * `FFT_SIZE, out_count);
        end

        if (error_count == 0)
            $display("TEST PASSED: %0d frames in, %0d frames out in natural order", FRAMES, out_count / `FFT_SIZE);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
