`include "fft_defs.vh"

module twiddle_rom_w64 (
    input  wire        [`INDEX_W-1:0] addr,
    output reg  signed [`DATA_W-1:0]  tw_re,
    output reg  signed [`DATA_W-1:0]  tw_im
);

    always @(*) begin
        case (addr)
            // TODO: one line per address, e.g. 6'd1: begin tw_re = 16'sh7f62; tw_im = 16'shf374; end
            default: begin tw_re = 16'sh7fff; tw_im = 16'sh0000; end
        endcase
    end

endmodule
