module clk_gate (
    input  wire clk,
    input  wire en,
    output wire gclk
);

    reg en_latch;

    always @(*) begin
        if (!clk)
            en_latch = en;
    end

    assign gclk = clk & en_latch;

endmodule
