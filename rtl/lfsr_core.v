module lfsr_core (
    input        clk,
    input        rst_n,
    input        enable,      // shift each clock when high
    input        load,        // load seed (priority over enable)
    input  [7:0] seed_in,
    input  [7:0] taps,
    output [7:0] lfsr_out
);

    reg [7:0] lfsr;
    assign lfsr_out = lfsr;

    always @(posedge clk or negedge rst_n) begin
        if (!rst_n)
            lfsr <= 8'h00;
        else if (load)
            lfsr <= seed_in;
        else if (enable)
            lfsr <= {lfsr[6:0], ^(lfsr & taps)};
    end

endmodule
