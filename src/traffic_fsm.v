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
