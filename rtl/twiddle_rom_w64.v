`include "fft_defs.vh"

module twiddle_rom_w64 (
    input  wire        [`INDEX_W-1:0] addr,
    output reg  signed [`DATA_W-1:0]  tw_re,
    output reg  signed [`DATA_W-1:0]  tw_im
);

    wire [5:0] exponent = addr[3:0] * {addr[4], addr[5]};

    wire [1:0] quadrant = exponent[5:4];
    wire [3:0] step     = exponent[3:0];

    wire       swap     = (step > 4'd8);
    wire [3:0] mirrored = 4'd0 - step;
    wire [3:0] octant   = swap ? mirrored : step;

    reg [15:0] cos_mag;
    reg [15:0] sin_mag;

    always @(*) begin
        case (octant)
            4'd0: begin cos_mag = 16'd32768; sin_mag = 16'd0; end
            4'd1: begin cos_mag = 16'd32610; sin_mag = 16'd3212; end
            4'd2: begin cos_mag = 16'd32138; sin_mag = 16'd6393; end
            4'd3: begin cos_mag = 16'd31357; sin_mag = 16'd9512; end
            4'd4: begin cos_mag = 16'd30274; sin_mag = 16'd12540; end
            4'd5: begin cos_mag = 16'd28899; sin_mag = 16'd15447; end
            4'd6: begin cos_mag = 16'd27246; sin_mag = 16'd18205; end
            4'd7: begin cos_mag = 16'd25330; sin_mag = 16'd20788; end
            4'd8: begin cos_mag = 16'd23170; sin_mag = 16'd23170; end
            default: begin cos_mag = 16'd32768; sin_mag = 16'd0; end
        endcase
    end

    wire [15:0] c = swap ? sin_mag : cos_mag;
    wire [15:0] s = swap ? cos_mag : sin_mag;

    function [15:0] positive;
        input [15:0] mag;
        positive = (mag == 16'h8000) ? 16'h7fff : mag;
    endfunction

    function [15:0] negative;
        input [15:0] mag;
        negative = ~mag + 16'd1;
    endfunction

    always @(*) begin
        case (quadrant)
            2'd0:    begin tw_re = positive(c); tw_im = negative(s); end
            2'd1:    begin tw_re = negative(s); tw_im = negative(c); end
            2'd2:    begin tw_re = negative(c); tw_im = positive(s); end
            default: begin tw_re = 16'sh7fff;   tw_im = 16'sh0000;   end
        endcase
    end

endmodule