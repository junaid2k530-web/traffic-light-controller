`timescale 1ns / 1ns
// clock_divider.v
// Turns the 100 MHz system clock into a 1-cycle pulse once per second.
// DIV is a parameter so the testbench can use a small value and simulate fast.
// Behavioral: a counter in an always block.
module clock_divider #(parameter DIV = 100_000_000) (
    input  wire clk,       // 100 MHz
    input  wire rst,
    output reg  tick_1hz   // high for one clock cycle every second
);
    reg [26:0] count;

    always @(posedge clk) begin
        if (rst) begin
            count    <= 27'd0;
            tick_1hz <= 1'b0;
        end else if (count == DIV - 1) begin
            count    <= 27'd0;
            tick_1hz <= 1'b1;
        end else begin
            count    <= count + 1'b1;
            tick_1hz <= 1'b0;
        end
    end
endmodule
