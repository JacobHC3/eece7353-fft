`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests the full chip through its serial pins: six known frames must match DFT/64 within MAX_LSB_ERR, with idle clocks between input words.
module tb_fft64_top;
    localparam N            = `FFT_SIZE;
    localparam TEST_FRAMES  = 6;
    localparam FLUSH_FRAMES = 3;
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

    // Waveform helpers: set GTKWave Data Format > Analog > Step on out_mag to see each frame's spectrum.
    integer out_bin = 0;
    real    out_mag = 0.0;

    integer out_count = 0;
    integer error_count = 0;
    reg     word_phase = 1'b0;
    reg signed [`DATA_W-1:0] re_word;

    // Pair each real word with the imaginary word after it and store the result by output index.
    always @(negedge clk) begin
        if (rst_n && out_valid) begin
            if (!word_phase) begin
                re_word = out_data;
                if (out_sof !== (out_count % N == 0)) begin
                    error_count = error_count + 1;
                    $display("SOF ERROR at output %0d", out_count);
                end
            end else begin
                if (out_count < TEST_FRAMES*N) begin
                    y_re[out_count] = re_word;
                    y_im[out_count] = out_data;
                end
                out_bin = out_count % N;
                out_mag = $sqrt($itor(re_word) * re_word + $itor($signed(out_data)) * $signed(out_data));
                out_count = out_count + 1;
            end
            word_phase = ~word_phase;
        end
    end

    // Send one input word, and after every eleventh word hold in_valid low for a clock with X on the data bus.
    task send_word(input [`DATA_W-1:0] word, input integer word_number);
        begin
            @(negedge clk);
            in_valid = 1'b1;
            in_data  = word;
            if (word_number % 11 == 7) begin
                @(negedge clk);
                in_valid = 1'b0;
                in_data  = 16'hxxxx;
            end
        end
    endtask

    integer frame_i, n, k, seed, worst_bin, word_number;
    real    angle, ref_re, ref_im, err, max_err, sig_pow, err_pow;

    initial begin
        $dumpfile("sim/tb_fft64_top.vcd");
        $dumpvars(0, tb_fft64_top);
        seed = 7353;

        for (frame_i = 0; frame_i < TEST_FRAMES; frame_i = frame_i + 1)
            for (n = 0; n < N; n = n + 1) begin
                case (frame_i)
                    // Impulse at n = 0: flat spectrum, every bin 16384/64 = 256.
                    0: begin x_re[frame_i*N+n] = (n == 0) ? 16'sd16384 : 16'sd0; x_im[frame_i*N+n] = 0; end
                    // DC: all energy in bin 0, value 8192.
                    1: begin x_re[frame_i*N+n] = 16'sd8192; x_im[frame_i*N+n] = 0; end
                    // Complex tone on bin 5: one bin of 16384.
                    2: begin angle = 2.0 * PI * 5 * n / N;
                             x_re[frame_i*N+n] = $rtoi($floor(16384.0 * $cos(angle) + 0.5));
                             x_im[frame_i*N+n] = $rtoi($floor(16384.0 * $sin(angle) + 0.5)); end
                    // Real cosine on bin 13: bins 13 and 51, 8192 each.
                    3: begin angle = 2.0 * PI * 13 * n / N;
                             x_re[frame_i*N+n] = $rtoi($floor(16384.0 * $cos(angle) + 0.5));
                             x_im[frame_i*N+n] = 0; end
                    // Alternating +/-: Nyquist, bin 32.
                    4: begin x_re[frame_i*N+n] = (n % 2) ? -16'sd16384 : 16'sd16384; x_im[frame_i*N+n] = 0; end
                    // Random full-scale data.
                    default: begin x_re[frame_i*N+n] = $random(seed); x_im[frame_i*N+n] = $random(seed); end
                endcase
            end

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // Zero frames after the test frames push the last results out of the reorder buffer.
        word_number = 0;
        for (frame_i = 0; frame_i < TEST_FRAMES + FLUSH_FRAMES; frame_i = frame_i + 1)
            for (n = 0; n < N; n = n + 1) begin
                send_word((frame_i < TEST_FRAMES) ? x_re[frame_i*N+n] : 16'd0, word_number);
                send_word((frame_i < TEST_FRAMES) ? x_im[frame_i*N+n] : 16'd0, word_number + 1);
                word_number = word_number + 2;
            end
        @(negedge clk);
        in_valid = 1'b0;
        repeat (20) @(negedge clk);

        if (out_count < TEST_FRAMES*N) begin
            error_count = error_count + 1;
            $display("TIMEOUT: %0d of %0d outputs", out_count, TEST_FRAMES*N);
        end

        // Compare each bin with a direct DFT / 64 of the input and track the worst error and SNR per frame.
        for (frame_i = 0; frame_i < TEST_FRAMES; frame_i = frame_i + 1) begin
            max_err = 0.0; sig_pow = 0.0; err_pow = 0.0; worst_bin = 0;
            for (k = 0; k < N; k = k + 1) begin
                ref_re = 0.0; ref_im = 0.0;
                for (n = 0; n < N; n = n + 1) begin
                    angle  = -2.0 * PI * n * k / N;
                    ref_re = ref_re + x_re[frame_i*N+n] * $cos(angle) - x_im[frame_i*N+n] * $sin(angle);
                    ref_im = ref_im + x_re[frame_i*N+n] * $sin(angle) + x_im[frame_i*N+n] * $cos(angle);
                end
                ref_re = ref_re / N;
                ref_im = ref_im / N;
                err = $sqrt((y_re[frame_i*N+k] - ref_re) * (y_re[frame_i*N+k] - ref_re) +
                            (y_im[frame_i*N+k] - ref_im) * (y_im[frame_i*N+k] - ref_im));
                if (err > max_err) begin max_err = err; worst_bin = k; end
                sig_pow = sig_pow + ref_re * ref_re + ref_im * ref_im;
                err_pow = err_pow + err * err;
                if (frame_i >= 2 && frame_i <= 4 && (ref_re * ref_re + ref_im * ref_im) > 100.0 * 100.0)
                    $display("  frame %0d bin %2d: got (%6d, %6d)  expected (%9.1f, %9.1f)",
                             frame_i, k, y_re[frame_i*N+k], y_im[frame_i*N+k], ref_re, ref_im);
            end
            $display("frame %0d: max error %5.2f LSB at bin %0d, SNR %6.1f dB",
                     frame_i, max_err, worst_bin, 10.0 * $log10(sig_pow / (err_pow + 1e-9)));
            if (max_err > MAX_LSB_ERR) error_count = error_count + 1;
        end

        if (error_count == 0)
            $display("TEST PASSED: %0d frames within %0d LSB of DFT/64", TEST_FRAMES, MAX_LSB_ERR);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
