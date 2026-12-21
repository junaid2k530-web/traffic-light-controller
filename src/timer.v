`timescale 1ns / 1ns
// timer.v
// Loadable down-counter. The FSM loads the time for the new state,
// the timer counts down once per second, and 'done' tells the FSM time is up.
module timer (
    input  wire       clk,
    input  wire       rst,
    input  wire       tick,       // 1 Hz enable
    input  wire       load,       // load a new duration
    input  wire [5:0] duration,   // seconds
    output reg  [5:0] count,      // seconds left (shown on the 7-segment)
    output reg        done        // 1 when count has reached 0
);
    always @(posedge clk) begin
        if (rst)
            count <= 6'd0;
        else if (load)
            count <= duration;
        else if (tick && count != 6'd0)
            count <= count - 1'b1;
    end

    always @(*) begin
        done = (count == 6'd0);
    end
endmodule
