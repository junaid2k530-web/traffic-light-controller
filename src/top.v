`timescale 1ns / 1ns
// top.v
// Top level of the Traffic Light Controller (simulation design, no FPGA board).
// Connects the clock divider, timer, FSM and 7-segment decoder.
module top #(
    parameter DIV = 100_000_000      // clock cycles per "second"; set small in the testbench
) (
    input  wire       clk,           // system clock (100 MHz)
    input  wire       rst,           // synchronous reset, active high
    input  wire       ped_btn,       // pedestrian request button
    input  wire       emergency,     // emergency vehicle override
    input  wire       night_mode,    // night mode (blinking yellow)
    output wire [2:0] ns_light,      // North-South {R,Y,G}
    output wire [2:0] ew_light,      // East-West   {R,Y,G}
    output wire       walk,          // pedestrian WALK light
    output wire [5:0] time_left,     // seconds left in the current light
    output wire [6:0] seg_tens,      // 7-segment pattern, tens digit
    output wire [6:0] seg_ones       // 7-segment pattern, ones digit
);
    // ---- 1 second tick ----
    wire tick;
    clock_divider #(.DIV(DIV)) u_div (
        .clk(clk), .rst(rst), .tick_1hz(tick)
    );

    // ---- Blink signal for night mode (toggles every second) ----
    reg blink;
    always @(posedge clk) begin
        if (rst)       blink <= 1'b0;
        else if (tick) blink <= ~blink;
    end

    // ---- Timer and FSM ----
    wire       t_load, t_done;
    wire [5:0] t_dur;
    wire [2:0] state;

    timer u_timer (
        .clk(clk), .rst(rst), .tick(tick),
        .load(t_load), .duration(t_dur),
        .count(time_left), .done(t_done)
    );

    traffic_fsm u_fsm (
        .clk(clk), .rst(rst),
        .timer_done(t_done), .ped_req(ped_btn),
        .emergency(emergency), .night_mode(night_mode), .blink(blink),
        .timer_load(t_load), .duration(t_dur),
        .ns_light(ns_light), .ew_light(ew_light), .walk(walk),
        .state(state)
    );

    // ---- Countdown on two 7-segment digits ----
    seven_seg u_seg (
        .value(time_left), .seg_tens(seg_tens), .seg_ones(seg_ones)
    );
endmodule
