`include "fft_defs.vh"
`timescale 1ns/1ps

module tb_in_deser;
    localparam SAMPLES = 150;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_valid = 1'b0;
    reg [`DATA_W-1:0] in_data = {`DATA_W{1'b0}};
    wire [`CNT_W-1:0] count;
    wire out_en;
    wire [`DATA_W-1:0] out_re;
    wire [`DATA_W-1:0] out_im;
    wire [`INDEX_W-1:0] out_idx;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    // in_deser uses the count LSB to tell real words from imaginary words, so the real controller drives it.
    fft_ctrl ctrl (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (in_valid),
        .count    (count)
    );

    in_deser dut (
        .clk      (clk),
        .rst_n    (rst_n),
        .in_valid (in_valid),
        .in_data  (in_data),
        .count    (count),
        .out_en   (out_en),
        .out_re   (out_re),
        .out_im   (out_im),
        .out_idx  (out_idx)
    );

    integer s;
    integer received_count = 0;
    integer error_count = 0;
    reg prev_out_en = 1'b0;

    // Sample s is sent as real word 16'h1000+s, then imaginary word 16'h8000+s.
    // Every out_en must carry the next sample in order, where out_idx = s mod 64.
    always @(negedge clk) begin
        if (out_en) begin
            if (out_re !== 16'h1000 + received_count ||
                out_im !== 16'h8000 + received_count ||
                out_idx !== received_count[`INDEX_W-1:0]) begin
                error_count = error_count + 1;
                $display("MISMATCH sample %0d: re=%h im=%h idx=%0d, expected re=%h im=%h idx=%0d",
                         received_count, out_re, out_im, out_idx,
                         16'h1000 + received_count, 16'h8000 + received_count,
                         received_count[`INDEX_W-1:0]);
            end
            received_count = received_count + 1;
        end

        // Check if out_en is more than a single-clock pulse.
        if (out_en && prev_out_en) begin
            error_count = error_count + 1;
            $display("out_en HIGH FOR TWO CLOCKS at sample %0d", received_count);
        end
        prev_out_en = out_en;
    end

    initial begin
        $dumpfile("sim/tb_in_deser.vcd");
        $dumpvars(0, tb_in_deser);

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // Iterate and send the test samples, including occasional gaps.
        for (s = 0; s < SAMPLES; s = s + 1) begin
            // Real word.
            @(negedge clk);
            in_valid = 1'b1;
            in_data  = 16'h1000 + s;

            // Every seventh sample, a one-clock gap between the real and imaginary words.
            if (s % 7 == 3) begin
                @(negedge clk);
                in_valid = 1'b0;
            end

            // Imaginary word.
            @(negedge clk);
            in_valid = 1'b1;
            in_data  = 16'h8000 + s;

            // Every fifth sample, a one-clock gap before the next sample.
            if (s % 5 == 4) begin
                @(negedge clk);
                in_valid = 1'b0;
            end
        end

        @(negedge clk);
        in_valid = 1'b0;
        // Wait for the remaining samples to be processed.
        repeat (4) @(negedge clk);

        if (received_count != SAMPLES) begin
            error_count = error_count + 1;
            $display("COUNT MISMATCH: sent %0d samples, received %0d", SAMPLES, received_count);
        end

        if (error_count == 0)
            $display("TEST PASSED: %0d samples, index wrapped past %0d", received_count, `FFT_SIZE-1);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
