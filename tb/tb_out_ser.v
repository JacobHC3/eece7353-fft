`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests that each in_en produces a real word then an imaginary word back to back, with out_sof on bin 0.
module tb_out_ser;
    localparam SAMPLES = 150;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_en = 1'b0;
    reg signed [`DATA_W-1:0]  in_re = {`DATA_W{1'b0}};
    reg signed [`DATA_W-1:0]  in_im = {`DATA_W{1'b0}};
    reg        [`INDEX_W-1:0] in_idx = {`INDEX_W{1'b0}};
    wire                      out_valid;
    wire       [`DATA_W-1:0]  out_data;
    wire                      out_sof;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    out_ser dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_en     (in_en),
        .in_re     (in_re),
        .in_im     (in_im),
        .in_idx    (in_idx),
        .out_valid (out_valid),
        .out_data  (out_data),
        .out_sof   (out_sof)
    );

    integer error_count = 0;
    integer sample_count = 0;
    integer word_count = 0;
    reg     expect_imag = 1'b0;

    // Sample s is sent as re = 16'h1000+s and im = 16'h8000+s, so each expected word follows from the sample count.
    always @(negedge clk) begin
        if (rst_n) begin
            if (out_valid) begin
                word_count = word_count + 1;
                if (!expect_imag) begin
                    if (out_data !== 16'h1000 + sample_count || out_sof !== (sample_count % `FFT_SIZE == 0)) begin
                        error_count = error_count + 1;
                        if (error_count <= 5)
                            $display("REAL WORD ERROR sample %0d: data=%h sof=%b", sample_count, out_data, out_sof);
                    end
                    expect_imag = 1'b1;
                end else begin
                    if (out_data !== 16'h8000 + sample_count || out_sof !== 1'b0) begin
                        error_count = error_count + 1;
                        if (error_count <= 5)
                            $display("IMAG WORD ERROR sample %0d: data=%h sof=%b", sample_count, out_data, out_sof);
                    end
                    expect_imag = 1'b0;
                    sample_count = sample_count + 1;
                end
            end else if (expect_imag) begin
                error_count = error_count + 1;
                if (error_count <= 5)
                    $display("GAP BETWEEN REAL AND IMAG WORDS at sample %0d", sample_count);
            end
        end
    end

    integer s;

    initial begin
        $dumpfile("sim/tb_out_ser.vcd");
        $dumpvars(0, tb_out_ser);

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        for (s = 0; s < SAMPLES; s = s + 1) begin
            @(negedge clk);
            in_en  = 1'b1;
            in_re  = 16'h1000 + s;
            in_im  = 16'h8000 + s;
            in_idx = s[`INDEX_W-1:0];
            // Junk values on the inputs while in_en is low, which must be ignored.
            @(negedge clk);
            in_en  = 1'b0;
            in_re  = 16'habcd;
            in_im  = 16'hdcba;
            in_idx = {`INDEX_W{1'b0}};
            if (s % 7 == 3) repeat (2) @(negedge clk);
        end
        repeat (4) @(negedge clk);

        if (sample_count != SAMPLES || word_count != 2 * SAMPLES) begin
            error_count = error_count + 1;
            $display("COUNT MISMATCH: %0d samples, %0d words, expected %0d and %0d",
                     sample_count, word_count, SAMPLES, 2 * SAMPLES);
        end

        if (error_count == 0)
            $display("TEST PASSED: %0d samples, %0d words", sample_count, word_count);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
