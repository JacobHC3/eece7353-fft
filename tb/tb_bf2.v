`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests bf2 at DELAY 16, 4 and 1 against the expected halved sum and difference, including the -j rotation of the second input.
module tb_bf2;
    localparam FRAMES  = 5;
    localparam SAMPLES = FRAMES * `FFT_SIZE;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_en = 1'b0;
    reg signed [`DATA_W-1:0]  in_re = {`DATA_W{1'b0}};
    reg signed [`DATA_W-1:0]  in_im = {`DATA_W{1'b0}};
    reg        [`INDEX_W-1:0] in_idx = {`INDEX_W{1'b0}};

    reg signed [`DATA_W-1:0] stim_re [0:SAMPLES-1];
    reg signed [`DATA_W-1:0] stim_im [0:SAMPLES-1];

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    // One bf2 instance per DELAY value, all fed the same input stream.
    genvar stage_i;
    generate
        for (stage_i = 0; stage_i < 3; stage_i = stage_i + 1) begin : stage
            localparam DELAY = (stage_i == 0) ? 16 : (stage_i == 1) ? 4 : 1;

            wire                      out_en;
            wire signed [`DATA_W-1:0] out_re;
            wire signed [`DATA_W-1:0] out_im;
            wire       [`INDEX_W-1:0] out_idx;

            bf2 #(.DELAY(DELAY)) dut (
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

            integer out_count = 0;
            integer error_count = 0;
            integer group_pos, first_pos, second_pos;
            integer b_re, b_im;
            reg rotate;
            reg signed [`DATA_W:0] exp_re, exp_im;

            // Find the two inputs paired for this output, rotate the second by -j when its index bit is set, then expect the halved sum or difference.
            always @(negedge clk) begin
                if (out_en) begin
                    group_pos  = out_count % (2*DELAY);
                    first_pos  = out_count - group_pos + (group_pos % DELAY);
                    second_pos = first_pos + DELAY;
                    rotate     = ((second_pos % `FFT_SIZE) & (2*DELAY)) != 0;
                    if (rotate) begin
                        b_re = stim_im[second_pos];
                        b_im = -stim_re[second_pos];
                    end else begin
                        b_re = stim_re[second_pos];
                        b_im = stim_im[second_pos];
                    end
                    if (group_pos < DELAY) begin
                        exp_re = stim_re[first_pos] + b_re;
                        exp_im = stim_im[first_pos] + b_im;
                    end else begin
                        exp_re = stim_re[first_pos] - b_re;
                        exp_im = stim_im[first_pos] - b_im;
                    end
                    if (out_re !== exp_re[`DATA_W:1] || out_im !== exp_im[`DATA_W:1] ||
                        out_idx !== out_count[`INDEX_W-1:0]) begin
                        error_count = error_count + 1;
                        if (error_count <= 5)
                            $display("DELAY=%0d MISMATCH output %0d (rotate=%0d): got (%0d, %0d) idx %0d, expected (%0d, %0d) idx %0d",
                                     DELAY, out_count, rotate, out_re, out_im, out_idx,
                                     exp_re[`DATA_W:1], exp_im[`DATA_W:1], out_count[`INDEX_W-1:0]);
                    end
                    out_count = out_count + 1;
                end
            end
        end
    endgenerate

    integer s;
    integer seed = 7353;
    integer total_errors;

    initial begin
        $dumpfile("sim/tb_bf2.vcd");
        $dumpvars(0, tb_bf2);

        // Frame 1 is all full-scale values, including -32768 into the -j rotation (negates to +32768).
        for (s = 0; s < SAMPLES; s = s + 1) begin
            stim_re[s] = $random(seed);
            stim_im[s] = $random(seed);
            if (s >= `FFT_SIZE && s < 2*`FFT_SIZE) begin
                stim_re[s] = (s % 3 == 0) ? 16'sh7fff : 16'sh8000;
                stim_im[s] = (s % 5 == 0) ? 16'sh8000 : 16'sh7fff;
            end
        end

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // One sample every two clocks, like in_deser, with an extra idle clock every ninth sample.
        for (s = 0; s < SAMPLES; s = s + 1) begin
            @(negedge clk);
            in_en  = 1'b1;
            in_re  = stim_re[s];
            in_im  = stim_im[s];
            in_idx = s[`INDEX_W-1:0];
            @(negedge clk);
            in_en  = 1'b0;
            if (s % 9 == 4) @(negedge clk);
        end
        repeat (4) @(negedge clk);

        // The last DELAY outputs stay in the delay line because no more input arrives to push them out.
        total_errors = stage[0].error_count + stage[1].error_count + stage[2].error_count;
        if (stage[0].out_count != SAMPLES - 16) total_errors = total_errors + 1;
        if (stage[1].out_count != SAMPLES - 4)  total_errors = total_errors + 1;
        if (stage[2].out_count != SAMPLES - 1)  total_errors = total_errors + 1;
        $display("DELAY=16: %0d outputs, %0d errors", stage[0].out_count, stage[0].error_count);
        $display("DELAY=4:  %0d outputs, %0d errors", stage[1].out_count, stage[1].error_count);
        $display("DELAY=1:  %0d outputs, %0d errors", stage[2].out_count, stage[2].error_count);

        if (total_errors == 0)
            $display("TEST PASSED: %0d samples into each stage", SAMPLES);
        else
            $display("TEST FAILED: %0d errors", total_errors);
        $finish;
    end

endmodule
