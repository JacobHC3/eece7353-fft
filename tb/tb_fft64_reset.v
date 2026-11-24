`include "fft_defs.vh"
`timescale 1ns/1ps

module tb_fft64_reset;
    localparam N            = `FFT_SIZE;
    localparam PRE_SAMPLES  = 2*N + 37;
    localparam TEST_FRAMES  = 4;
    localparam FLUSH_FRAMES = 3;
    localparam RESET_CLOCKS = 3;
    localparam MAX_LSB_ERR  = 4;
    localparam real PI      = 3.14159265358979323846;

    reg clk = 1'b0;
    reg rst_n = 1'b0;
    reg in_valid = 1'b0;
    reg  [`DATA_W-1:0] in_data = {`DATA_W{1'b0}};
    wire               out_valid;
    wire [`DATA_W-1:0] out_data;
    wire               out_sof;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    fft64_top dut (
        .clk       (clk),
        .rst_n     (rst_n),
        .in_valid  (in_valid),
        .in_data   (in_data),
        .out_valid (out_valid),
        .out_data  (out_data),
        .out_sof   (out_sof)
    );

    reg signed [`DATA_W-1:0] x_re [0:TEST_FRAMES*N-1];
    reg signed [`DATA_W-1:0] x_im [0:TEST_FRAMES*N-1];
    reg signed [`DATA_W-1:0] y_re [0:TEST_FRAMES*N-1];
    reg signed [`DATA_W-1:0] y_im [0:TEST_FRAMES*N-1];

    integer pre_outputs = 0;
    integer out_count = 0;
    integer error_count = 0;
    reg     after_reset = 1'b0;
    reg     word_phase = 1'b0;
    reg signed [`DATA_W-1:0] re_word;

    reg rst_n_prev = 1'b0;
    always @(negedge clk) begin
        if (!rst_n && !rst_n_prev && out_valid) begin
            error_count = error_count + 1;
            $display("RESET ERROR at %0t: out_valid high during reset", $time);
        end
        rst_n_prev <= rst_n;
    end

    always @(negedge clk) begin
        if (rst_n && out_valid) begin
            if (!after_reset) begin
                if (word_phase) pre_outputs = pre_outputs + 1;
            end else begin
                if (!word_phase) begin
                    re_word = out_data;
                    if (out_sof !== (out_count % N == 0)) begin
                        error_count = error_count + 1;
                        $display("SOF ERROR at output %0d after reset", out_count);
                    end
                end else begin
                    if (out_count < TEST_FRAMES*N) begin
                        y_re[out_count] = re_word;
                        y_im[out_count] = out_data;
                    end
                    out_count = out_count + 1;
                end
            end
            word_phase = ~word_phase;
        end
    end

    task send_word(input [`DATA_W-1:0] word);
        begin
            @(negedge clk);
            in_valid = 1'b1;
            in_data  = word;
        end
    endtask

    integer frame_i, n, k, seed, worst_bin;
    real    angle, ref_re, ref_im, err, max_err, sig_pow, err_pow;

    initial begin
        $dumpfile("sim/tb_fft64_reset.vcd");
        $dumpvars(0, tb_fft64_reset);
        seed =