// design.sv : Traffic Light Controller (all design modules in one file for EDA Playground)

// ===================== clock_divider.v =====================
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

// ===================== timer.v =====================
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

// ===================== traffic_fsm.v =====================
`timescale 1ns / 1ns
// traffic_fsm.v
// Main controller: a Moore FSM for a 2-road junction (North-South, East-West).
// Behavioral: state register + case-statement next-state logic + case-statement outputs.
//
// Priority of inputs: emergency > night mode > pedestrian request > normal cycle.
module traffic_fsm #(
    parameter T_GREEN  = 6'd10,  // seconds
    parameter T_YELLOW = 6'd3,
    parameter T_WALK   = 6'd8
) (
    input  wire       clk,
    input  wire       rst,
    input  wire       timer_done,
    input  wire       ped_req,     // pedestrian button
    input  wire       emergency,   // emergency override switch
    input  wire       night_mode,  // night mode switch
    input  wire       blink,       // slow square wave for blinking yellow
    output reg        timer_load,
    output reg  [5:0] duration,
    output reg  [2:0] ns_light,    // {red, yellow, green}
    output reg  [2:0] ew_light,    // {red, yellow, green}
    output reg        walk,        // pedestrian WALK light
    output reg  [2:0] state        // current state (for testbench / debug)
);
    // ---------------- State encoding ----------------
    localparam NS_GREEN  = 3'd0,
               NS_YELLOW = 3'd1,
               EW_GREEN  = 3'd2,
               EW_YELLOW = 3'd3,
               PED_A     = 3'd4,  // all red + walk, then EW green
               PED_B     = 3'd5,  // all red + walk, then NS green
               EMERG     = 3'd6,  // all red (emergency vehicle)
               NIGHT     = 3'd7;  // blinking yellow both roads

    localparam RED = 3'b100, YELLOW = 3'b010, GREEN = 3'b001, OFF = 3'b000;

    reg [2:0] next_state;
    reg       ped_pending;   // remembers a button press until it is served
    reg       first;         // 1 right after reset, so the first green gets loaded

    // ---------------- State register ----------------
    always @(posedge clk) begin
        if (rst) begin
            state <= NS_GREEN;
            first <= 1'b1;
        end else begin
            state <= next_state;
            first <= 1'b0;
        end
    end

    // ---------------- Pedestrian request latch ----------------
    always @(posedge clk) begin
        if (rst)
            ped_pending <= 1'b0;
        else if (state == PED_A || state == PED_B)
            ped_pending <= 1'b0;          // request served
        else if (ped_req)
            ped_pending <= 1'b1;          // remember the press
    end

    // ---------------- Next-state logic ----------------
    always @(*) begin
        next_state = state;
        if (first)
            next_state = state;                       // wait one cycle after reset
        else if (emergency)
            next_state = EMERG;
        else if (night_mode)
            next_state = NIGHT;
        else begin
            case (state)
                NS_GREEN:  if (timer_done) next_state = NS_YELLOW;
                NS_YELLOW: if (timer_done) next_state = ped_pending ? PED_A : EW_GREEN;
                EW_GREEN:  if (timer_done) next_state = EW_YELLOW;
                EW_YELLOW: if (timer_done) next_state = ped_pending ? PED_B : NS_GREEN;
                PED_A:     if (timer_done) next_state = EW_GREEN;
                PED_B:     if (timer_done) next_state = NS_GREEN;
                EMERG:     next_state = NS_GREEN;     // switch released
                NIGHT:     next_state = NS_GREEN;     // switch released
                default:   next_state = NS_GREEN;
            endcase
        end
    end

    // ---------------- Timer control ----------------
    // Load the timer whenever the state changes (and once after reset).
    always @(*) begin
        timer_load = first || (next_state != state);
        case (next_state)
            NS_GREEN, EW_GREEN:   duration = T_GREEN;
            NS_YELLOW, EW_YELLOW: duration = T_YELLOW;
            PED_A, PED_B:         duration = T_WALK;
            default:              duration = 6'd0;
        endcase
    end

    // ---------------- Output logic (Moore) ----------------
    always @(*) begin
        ns_light = RED;
        ew_light = RED;
        walk     = 1'b0;
        case (state)
            NS_GREEN:  begin ns_light = GREEN;  ew_light = RED;    end
            NS_YELLOW: begin ns_light = YELLOW; ew_light = RED;    end
            EW_GREEN:  begin ns_light = RED;    ew_light = GREEN;  end
            EW_YELLOW: begin ns_light = RED;    ew_light = YELLOW; end
            PED_A,
            PED_B:     begin ns_light = RED;    ew_light = RED;    walk = 1'b1; end
            EMERG:     begin ns_light = RED;    ew_light = RED;    end
            NIGHT:     begin
                           ns_light = blink ? YELLOW : OFF;
                           ew_light = blink ? YELLOW : OFF;
                       end
            default:   begin ns_light = RED;    ew_light = RED;    end
        endcase
    end
endmodule

// ===================== seven_seg.v =====================
`timescale 1ns / 1ns
// seven_seg.v
// Converts the seconds left (0-63) into two 7-segment patterns (tens and ones).
// Purely behavioral: a function holds the BCD-to-7-segment case table.
// Segment order is {g,f,e,d,c,b,a}, active low (0 = segment ON).
module seven_seg (
    input  wire [5:0] value,
    output reg  [6:0] seg_tens,
    output reg  [6:0] seg_ones
);
    function [6:0] decode;
        input [3:0] d;
        begin
            case (d)
                4'd0: decode = 7'b1000000;
                4'd1: decode = 7'b1111001;
                4'd2: decode = 7'b0100100;
                4'd3: decode = 7'b0110000;
                4'd4: decode = 7'b0011001;
                4'd5: decode = 7'b0010010;
                4'd6: decode = 7'b0000010;
                4'd7: decode = 7'b1111000;
                4'd8: decode = 7'b0000000;
                4'd9: decode = 7'b0010000;
                default: decode = 7'b1111111;   // blank
            endcase
        end
    endfunction

    always @(*) begin
        seg_tens = decode(value / 10);
        seg_ones = decode(value % 10);
    end
endmodule

// ===================== top.v =====================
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
