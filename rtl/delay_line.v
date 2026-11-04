module delay_line #(
    parameter DEPTH = 1,
    parameter WIDTH = 32
) (
    input  wire             clk,
    input  wire             rst_n,
    input  wire             en,
    input  wire [WIDTH-1:0] din,
    output wire [WIDTH-1:0] dout
);

    reg [WIDTH-1:0] entries [0:DEPTH-1];

    integer entry_i;

    always @(posedge clk) begin
        if (en) begin
            entries[0] <= din;
            for (entry_i = 1; entry_i <= DEPTH-1; entry_i = entry_i + 1) 
                entries[entry_i] <= entries[entry_i - 1];
        end 
    end

    assign dout = entries[DEPTH-1];

    wire unused_inputs = &{1'b0,rst_n};

endmodule
