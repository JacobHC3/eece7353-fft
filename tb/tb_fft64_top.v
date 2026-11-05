// Self-checking top-level testbench: drives the 16-bit serial pins, real word then imaginary word.
// Vector files: one complex sample per line, 8 hex digits {re[15:0], im[15:0]}.
`include "fft_defs.vh"
`timescale 1ns/1ps

module tb_fft64_top;

    localparam CLK_PERIOD_NS  = 5.0;
    localparam MAX_SAMPLES    = 4096;
    localparam TIMEOUT_CYCLES = 100000;
    localparam MAX_REPORTED   = 10;

    reg                clk = 1'b0;
    reg                rst_n = 1'b0;
    reg                in_valid = 1'b0;
    reg  [`DATA_W-1:0] in_data = {`DATA_W{1'b0}};
    wire               out_valid;
    wire [`DATA_W-1:0] out_data;
    wire               out_sof;

    reg [31:0] in_mem  [0:MAX_SAMPLES-1];
    reg [31:0] exp_mem [0:MAX_SAMPLES-1];

    reg [1023:0] vec_dir;
    reg [1023:0] vcd_path;
    reg [15:0]   out_re_word;
    reg          out_phase;
    integer sample_count;
    integer out_count;
    integer error_count;
    integer cycle_count;
    integer i;

    always #(CLK_PERIOD_NS/2.0) clk = ~clk;

    fft64_top dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (in_valid),
        .in_data   (in_data),
        .out_valid (out_valid),
        .out_data  (out_data),
        .out_sof   (out_sof)
    );

    // Scoreboard: pair the two output words, compare against the model in order, check out_sof on bin 0.
    always @(posedge clk) begin
        if (rst_n && out_valid) begin
            if (!out_phase) begin
                out_re_word = out_data;
                if (out_sof !== (out_count % `FFT_SIZE == 0)) begin
                    error_count = error_count + 1;
                    if (error_count <= MAX_REPORTED)
                        $display("SOF ERROR sample %0d: out_sof=%b", out_count, out_sof);
                end
            end else begin
                if ({out_re_word, out_data} !== exp_mem[out_count]) begin
                    error_count = error_count + 1;
                    if (error_count <= MAX_REPORTED)
                        $display("MISMATCH sample %0d: got re=%h im=%h, expected re=%h im=%h",
                                 out_count, out_re_word, out_data,
                                 exp_mem[out_count][31:16], exp_mem[out_count][15:0]);
                end
                out_count = out_count + 1;
            end
            out_phase = ~out_phase;
        end
    end

    initial begin
        if (!$value$plusargs("VEC_DIR=%s", vec_dir)) vec_dir = "vectors";
        if (!$value$plusargs("N=%d", sample_count))  sample_count = 256;
        if ($test$plusargs("WAVES")) begin
            if (!$value$plusargs("VCD=%s", vcd_path)) vcd_path = "sim/tb_fft64_top.vcd";
            $dumpfile(vcd_path);
            $dumpvars(0, tb_fft64_top);
        end

        $readmemh({vec_dir, "/random_in.hex"},  in_mem,  0, sample_count-1);
        $readmemh({vec_dir, "/random_exp.hex"}, exp_mem, 0, sample_count-1);

        out_count   = 0;
        error_count = 0;
        out_phase   = 1'b0;

        repeat (4) @(posedge clk);
        rst_n <= 1'b1;
        @(posedge clk);

        for (i = 0; i < sample_count; i = i + 1) begin
            in_valid <= 1'b1;
            in_data  <= in_mem[i][31:16];
            @(posedge clk);
            in_data  <= in_mem[i][15:0];
            @(posedge clk);
        end
        in_valid <= 1'b0;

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
