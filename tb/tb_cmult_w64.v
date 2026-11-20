`include "fft_defs.vh"
`timescale 1ns/1ps

// Tests every twiddle_rom_w64 entry, and that cmult_w64 outputs x * W64^e rounded to 16 bits, 2 clocks after in_en.
module tb_cmult_w64;
    localparam SAMPLES = 16 * `FFT_SIZE;
    localparam real PI = 3.14159265358979323846;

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

    reg        [`INDEX_W-1:0] rom_addr = {`INDEX_W{1'b0}};
    wire signed [`DATA_W-1:0] rom_re;
    wire signed [`DATA_W-1:0] rom_im;

    // Clock: 5 ns period = 200 MHz
    always #2.5 clk = ~clk;

    cmult_w64 dut (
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

    twiddle_rom_w64 rom (
        .addr  (rom_addr),
        .tw_re (rom_re),
        .tw_im (rom_im)
    );

    reg signed [`DATA_W-1:0] stim_re [0:SAMPLES-1];
    reg signed [`DATA_W-1:0] stim_im [0:SAMPLES-1];

    // The twiddle exponent is the low 4 bits of the frame position times its bit-reversed top 2 bits.
    function integer twiddle_exponent(input integer pos);
        twiddle_exponent = (pos % 16) * ((pos / 32) % 2 + 2 * ((pos / 16) % 2));
    endfunction

    // Round to nearest with halves rounding up, then saturate to the 16-bit signed range.
    function integer round_q15(input real value);
        begin
            round_q15 = $rtoi($floor(value + 0.5));
            if (round_q15 > 32767)  round_q15 = 32767;
            if (round_q15 < -32768) round_q15 = -32768;
        end
    endfunction

    integer error_count = 0;
    integer out_count = 0;
    integer exponent, tw_re, tw_im, exp_re, exp_im;
    real angle;

    // in_en delayed by two clocks, out_en must match.
    reg [1:0] en_history = 2'b00;
    always @(posedge clk) en_history <= {en_history[0], in_en};

    always @(negedge clk) begin
        if (out_en !== en_history[1]) begin
            error_count = error_count + 1;
            $display("LATENCY ERROR at %0t: out_en=%b, in_en two clocks ago=%b", $time, out_en, en_history[1]);
        end
        if (out_en) begin
            exponent = twiddle_exponent(out_count % `FFT_SIZE);
            angle    = -2.0 * PI * exponent / 64.0;
            tw_re    = round_q15(32768.0 * $cos(angle));
            tw_im    = round_q15(32768.0 * $sin(angle));
            exp_re   = round_q15(($itor(stim_re[out_count]) * tw_re - $itor(stim_im[out_count]) * tw_im) / 32768.0);
            exp_im   = round_q15(($itor(stim_re[out_count]) * tw_im + $itor(stim_im[out_count]) * tw_re) / 32768.0);
            if (out_re !== exp_re[`DATA_W-1:0] || out_im !== exp_im[`DATA_W-1:0] ||
                out_idx !== out_count[`INDEX_W-1:0]) begin
                error_count = error_count + 1;
                if (error_count <= 5)
                    $display("MISMATCH output %0d (W64^%0d): got (%0d, %0d) idx %0d, expected (%0d, %0d) idx %0d",
                             out_count, exponent, out_re, out_im, out_idx, exp_re, exp_im, out_count[`INDEX_W-1:0]);
            end
            out_count = out_count + 1;
        end
    end

    integer s, addr_i;
    integer seed = 64;

    initial begin
        $dumpfile("sim/tb_cmult_w64.vcd");
        $dumpvars(0, tb_cmult_w64);

        // Check every ROM address against the rounded twiddle it should hold.
        for (addr_i = 0; addr_i < `FFT_SIZE; addr_i = addr_i + 1) begin
            rom_addr = addr_i;
            #1;
            exponent = twiddle_exponent(addr_i);
            angle    = -2.0 * PI * exponent / 64.0;
            tw_re    = round_q15(32768.0 * $cos(angle));
            tw_im    = round_q15(32768.0 * $sin(angle));
            if (rom_re !== tw_re[`DATA_W-1:0] || rom_im !== tw_im[`DATA_W-1:0]) begin
                error_count = error_count + 1;
                $display("ROM MISMATCH addr %0d (W64^%0d): got (%0d, %0d), expected (%0d, %0d)",
                         addr_i, exponent, rom_re, rom_im, tw_re, tw_im);
            end
        end

        // Random data, with full-scale corners that overflow without saturation.
        for (s = 0; s < SAMPLES; s = s + 1) begin
            stim_re[s] = $random(seed);
            stim_im[s] = $random(seed);
            if (s % 17 == 0) begin stim_re[s] = 16'sh8000; stim_im[s] = 16'sh8000; end
            if (s % 19 == 0) begin stim_re[s] = 16'sh7fff; stim_im[s] = 16'sh8000; end
        end

        repeat (4) @(negedge clk);
        rst_n = 1'b1;

        // One sample every two clocks, with an extra idle clock every fifth sample.
        for (s = 0; s < SAMPLES; s = s + 1) begin
            @(negedge clk);
            in_en  = 1'b1;
            in_re  = stim_re[s];
            in_im  = stim_im[s];
            in_idx = s[`INDEX_W-1:0];
            @(negedge clk);
            in_en  = 1'b0;
            if (s % 5 == 2) @(negedge clk);
        end
        repeat (6) @(negedge clk);

        if (out_count != SAMPLES) begin
            error_count = error_count + 1;
            $display("COUNT MISMATCH: sent %0d, received %0d", SAMPLES, out_count);
        end

        if (error_count == 0)
            $display("TEST PASSED: ROM 64 entries, %0d products", out_count);
        else
            $display("TEST FAILED: %0d errors", error_count);
        $finish;
    end

endmodule
