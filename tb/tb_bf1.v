// Self-checking testbench for bf1. Set DELAY to the stage under test.
// Vector files: one complex sample per line, 8 hex digits {re[15:0], im[15:0]}.
`include "fft_defs.vh"
`timescale 1ns/1ps

module tb_bf1;

    localparam DELAY          = 32;
    localparam CLK_PERIOD_NS  = 5.0;
    localparam MAX_SAMPLES    = 4096;
    localparam TIMEOUT_CYCLES = 100000;
    localparam MAX_REPORTED   = 10;

    reg         clk = 1'b0;
    reg         rst_n = 1'b0;
    reg         in_en = 1'b0;
    reg  [15:0] in_re = 16'd0;
    reg  [15:0] in_im = 16'd0;
    reg  [`INDEX_W-1:0] in_idx = {`INDEX_W{1'b0}};
    wire        out_en;
    wire [15:0] out_re;
    wire [15:0] out_im;
    wire [`INDEX_W-1:0] out_idx;

    reg [31:0] in_mem  [0:MAX_SAMPLES-1];
    reg [31:0] exp_mem [0:MAX_SAMPLES-1];

    reg [1023:0] vec_dir;
    reg [1023:0] vcd_path;
    integer sample_count;
    integer out_count;
    integer error_count;
    integer cycle_count;
    integer i;

    always #(CLK_PERIOD_NS/2.0) clk = ~clk;

    bf1 #(.DELAY(DELAY)) dut (
        .clk    (clk),
        .rst_n  (rst_n),
        .in_en  (in_en),
        .in_re  (in_re),
        .in_im  (in_im),
        .in_idx (in_idx),
        .out_en (out_en),
        .out_re (out_re),
        .out_im (out_im),
        .out_idx(out_idx)
    );

    // Scoreboard: compare every output sample against the model, in order.
    always @(posedge clk) begin
        if (rst_n && out_en) begin
            if ({out_re, out_im} !== exp_mem[out_count]) begin
                error_count = error_count + 1;
                if (error_count <= MAX_REPORTED)
                    $display("MISMATCH sample %0d: got re=%h im=%h, expected re=%h im=%h",
                             out_count, out_re, out_im,
                             exp_mem[out_count][31:16], exp_mem[out_count][15:0]);
            end
            out_count = out_count + 1;
        end
    end

    initial begin
        if (!$value$plusargs("VEC_DIR=%s", vec_dir)) vec_dir = "vectors";
        if (!$value$plusargs("N=%d", sample_count))  sample_count = 256;
        if ($test$plusargs("WAVES")) begin
            if (!$value$plusargs("VCD=%s", vcd_path)) vcd_path = "sim/tb_bf1.vcd";
            $dumpfile(vcd_path);
            $dumpvars(0, tb_bf1);
        end

        $readmemh({vec_dir, "/bf1_in.hex"},  in_mem,  0, sample_count-1);
        $readmemh({vec_dir, "/bf1_exp.hex"}, exp_mem, 0, sample_count-1);

        out_count   = 0;
        error_count = 0;

        repeat (4) @(posedge clk);
        rst_n <= 1'b1;
        @(posedge clk);

        // Stimulus: one sample every 2 cycles, matching the 2 clk/sample core rate.
        for (i = 0; i < sample_count; i = i + 1) begin
            in_en <= 1'b1;
            {in_re, in_im} <= in_mem[i];
            in_idx <= i[`INDEX_W-1:0];
            @(posedge clk);
            in_en <= 1'b0;
            @(posedge clk);
        end

        cycle_count = 0;
        while (out_count < sample_count && cycle_count < TIMEOUT_CYCLES) begin
            @(posedge clk);
            cycle_count = cycle_count + 1;
        end

        if (out_count < sample_count) begin
            $display("TIMEOUT: received %0d of %0d samples", out_count, sample_count);
            error_count = error_count + 1;
        end

        if (error_count == 0)
            $display("TEST PASSED: %0d samples", out_count);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
