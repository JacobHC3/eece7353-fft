`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests that dout equals din after DEPTH enabled clocks and holds when en is low.
module tb_delay_line;
    localparam WIDTH = 8;
    localparam DEPTH = 4;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg en = 1'b0;
    reg [(WIDTH-1):0] din = {WIDTH{1'b0}};
    wire [(WIDTH-1):0] dout;
    

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    delay_line #(.DEPTH(DEPTH), .WIDTH(WIDTH)) dut (
        .clk   (clk),
        .rst_n (rst_n),
        .en    (en),
        .din   (din),
        .dout  (dout)
    );

    integer k;
    integer error_count = 0;
    reg [WIDTH-1:0] held;

    initial begin
        $dumpfile("sim/tb_delay_line.vcd");
        $dumpvars(0, tb_delay_line);

        // Startup sequence
        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // Feed the delay line with a simple sequence of values (k+1)
        for (k = 0; k < 4*DEPTH + 8; k = k + 1) begin
            @(negedge clk);
            en  = 1'b1;
            din = k + 1;
            // Verify the delay line output after the initial DEPTH samples once the first sample outputs
            if (k >= DEPTH && dout !== k + 1 - DEPTH) begin
                error_count = error_count + 1;
                $display("MISMATCH k=%0d: dout=%0d expected=%0d", k, dout, k + 1 - DEPTH);
            end

            // Does the delay line stop when enable goes low, checked every third sample
            if (k % 3 == 2) begin
                @(negedge clk);
                en   = 1'b0;
                held = dout;
                @(negedge clk);
                // Check that the output remains the same as the held value
                if (dout !== held) begin
                    error_count = error_count + 1;
                    $display("SHIFTED WITH en=0 after k=%0d: dout=%0d held=%0d", k, dout, held);
                end
            end
        end

        @(negedge clk);
        en = 1'b0;

        if (error_count == 0)
            $display("TEST PASSED: DEPTH=%0d, %0d samples", DEPTH, k);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule