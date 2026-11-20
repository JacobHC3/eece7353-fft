`include "fft_defs.vh"
`timescale 1ns/1ps

module tb_fft_ctrl;
    localparam CYCLES      = 500;
    localparam RESET_CYCLE = 400;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_valid = 1'b0;
    wire [`CNT_W-1:0] count;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    fft_ctrl dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (in_valid),
        .count    (count)
    );

    integer k;
    integer error_count = 0;
    integer expected_count = 0;
    integer wrap_count = 0;

    initial begin
        $dumpfile("sim/tb_fft_ctrl.vcd");
        $dumpvars(0, tb_fft_ctrl);

        // Startup sequence
        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        for (k = 0; k < CYCLES; k = k + 1) begin

            // Updates the expected count based on the input conditions.
            if (rst_n && in_valid) begin
                expected_count = expected_count + 1;
                if (expected_count % (2*`FFT_SIZE) == 0)
                    wrap_count = wrap_count + 1;
            end

            // Check if count incremented after the previous rising edge.
            @(negedge clk);
            if (count !== expected_count[`CNT_W-1:0]) begin
                error_count = error_count + 1;
                $display("MISMATCH k=%0d: count=%0d expected=%0d", k, count, expected_count[`CNT_W-1:0]);
            end

            // Reset again for two clocks partway through, count should go back to 0.
            if (k == RESET_CYCLE || k == RESET_CYCLE + 1) begin
                rst_n = 1'b0;
                expected_count = 0;
            end else begin
                rst_n = 1'b1;
            end

            // Set in_valid low on every fifth clock and the count should hold.
            in_valid = (k % 5 != 4);

        end

        // Stop driving data
        @(negedge clk);
        in_valid = 1'b0;

        if (error_count == 0)
            $display("TEST PASSED: %0d clocks, %0d wraps past %0d", CYCLES, wrap_count, 2*`FFT_SIZE-1);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule

