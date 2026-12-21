`timescale 10ms / 1ns
// tb_traffic.v
// Testbench for the Traffic Light Controller. It tests every feature and
// checks the outputs automatically, printing PASS/FAIL for each test.
//
// Speed-up: DIV = 10, so one "second" of the design = 10 clock cycles.
// The testbench timescale is 10 ms, so the clock period is 100 ms and
// 10 cycles = exactly 1 second: the waveform time axis reads in real seconds.
//   Green = 10 s, Yellow = 3 s, Walk = 8 s on the waveform ruler.
//
// Tests
//   1. Reset             -> starts in NS green with 10 s on the timer
//   2. Normal cycle      -> NS G -> NS Y -> EW G -> EW Y -> NS G, correct times
//   3. Pedestrian (NS)   -> button during NS green -> all red + WALK, then EW green
//   4. Pedestrian (EW)   -> button during EW green -> all red + WALK, then NS green
//   5. Emergency         -> all red at once, back to NS green when released
//   6. Night mode        -> both roads blink yellow, back to NS green when released
//   7. Priority          -> emergency wins over night mode
//   8. Reset mid-cycle   -> goes straight back to NS green
//   Always running: never both green, WALK only when all red, 7-seg matches time_left
module tb_traffic;
    // ---------------- Signals ----------------
    reg        clk = 0;
    reg        rst = 1;
    reg        ped_btn = 0, emergency = 0, night_mode = 0;
    wire [2:0] ns_light, ew_light;
    wire       walk;
    wire [5:0] time_left;
    wire [6:0] seg_tens, seg_ones;

    localparam real SEC_R = 100.0;
    localparam SEC = 100;                       // one second = 100 time units of 10 ms
    localparam RED = 3'b100, YEL = 3'b010, GRN = 3'b001, OFF = 3'b000;

    top #(.DIV(10)) dut (
        .clk(clk), .rst(rst), .ped_btn(ped_btn),
        .emergency(emergency), .night_mode(night_mode),
        .ns_light(ns_light), .ew_light(ew_light), .walk(walk),
        .time_left(time_left), .seg_tens(seg_tens), .seg_ones(seg_ones)
    );

    always #5 clk = ~clk;                       // clock period 100 ms in this simulation

    // ---------------- State name (set the waveform radix to ASCII) ----------------
    reg [8*9:1] state_name;
    always @(*) begin
        case (dut.state)
            3'd0: state_name = "NS_GREEN ";
            3'd1: state_name = "NS_YELLOW";
            3'd2: state_name = "EW_GREEN ";
            3'd3: state_name = "EW_YELLOW";
            3'd4: state_name = "PED_A    ";
            3'd5: state_name = "PED_B    ";
            3'd6: state_name = "EMERGENCY";
            3'd7: state_name = "NIGHT    ";
            default: state_name = "UNKNOWN  ";
        endcase
    end

    // ---------------- Extra signals that make the waveform easy to read ----------------
    // Which test is running (ASCII radix in the waveform)
    reg [8*12:1] test_name = "Power on    ";


    // One wire per lamp, so each light is its own coloured trace
    wire NS_RED = ns_light[2], NS_YELLOW = ns_light[1], NS_GREEN = ns_light[0];
    wire EW_RED = ew_light[2], EW_YELLOW = ew_light[1], EW_GREEN = ew_light[0];
    wire WALK   = walk;

    // Small text picture of one traffic light
    function [8*3:1] lamp(input [2:0] l);
        case (l)
            3'b001:  lamp = "[G]";
            3'b010:  lamp = "[Y]";
            3'b100:  lamp = "[R]";
            default: lamp = "[ ]";
        endcase
    endfunction

    // Plain-English meaning of each state
    reg [8*44:1] meaning;
    always @(*) begin
        case (dut.state)
            3'd0: meaning = "North-South cars go";
            3'd1: meaning = "North-South slowing down";
            3'd2: meaning = "East-West cars go";
            3'd3: meaning = "East-West slowing down";
            3'd4: meaning = "All cars stop, pedestrians cross";
            3'd5: meaning = "All cars stop, pedestrians cross";
            3'd6: meaning = "EMERGENCY: all red for ambulance";
            3'd7: meaning = "Night mode: both roads blink yellow";
            default: meaning = "?";
        endcase
    end

    // Short version of the meaning for the waveform (every text is 12 characters,
    // so the waveform shows no empty boxes)
    reg [8*12:1] wave_note;
    always @(*) begin
        case (dut.state)
            3'd0: wave_note = "NS cars go  ";
            3'd1: wave_note = "NS slowing  ";
            3'd2: wave_note = "EW cars go  ";
            3'd3: wave_note = "EW slowing  ";
            3'd4: wave_note = "People cross";
            3'd5: wave_note = "People cross";
            3'd6: wave_note = "AMBULANCE   ";
            3'd7: wave_note = "Night blink ";
            default: wave_note = "?           ";
        endcase
    end

    // ---------------- Bookkeeping ----------------
    integer errors = 0;
    integer test_errors = 0;

    task fail(input [8*60:1] msg);
        begin
            $display("   ERROR at %t: %0s", $time, msg);
            errors = errors + 1;
            test_errors = test_errors + 1;
        end
    endtask

    task start_test(input [8*60:1] name, input [8*12:1] label);
        begin
            test_errors = 0;
            test_name = label;
            $display("");
            $display("==================================================================");
            $display(" %0s   (starts at %0t)", name, $time);
            $display("==================================================================");
        end
    endtask

    task end_test(input [8*60:1] name);
        begin
            if (test_errors == 0) $display("   PASS: %0s", name);
            else                  $display("   FAIL: %0s (%0d errors)", name, test_errors);
        end
    endtask

    // Check the lights right now
    task expect_lights(input [2:0] ns, input [2:0] ew, input w);
        begin
            if (ns_light !== ns || ew_light !== ew || walk !== w) begin
                $display("   expected NS=%b EW=%b WALK=%b, got NS=%b EW=%b WALK=%b",
                         ns, ew, w, ns_light, ew_light, walk);
                fail("wrong lights");
            end
        end
    endtask

    // Wait until the FSM reaches a state, with a time limit
    task wait_state(input [2:0] s, input integer max_sec);
        integer t;
        begin
            t = 0;
            while (dut.state !== s && t < max_sec * SEC) begin
                #10; t = t + 10;
            end
            if (dut.state !== s) fail("state not reached in time");
        end
    endtask

    // Measure how long the FSM stays in its current state (in design seconds)
    task measure_state(input integer expected_sec);
        integer t;
        reg [2:0] s;
        begin
            s = dut.state; t = 0;
            while (dut.state === s && t < 100 * SEC) begin
                #10; t = t + 10;
            end
            if ((t + SEC/2) / SEC != expected_sec) begin
                $display("   %0s lasted %0d s, expected %0d s", state_name, (t + SEC/2) / SEC, expected_sec);
                fail("wrong duration");
            end else
                $display("   state lasted %0d s  OK", expected_sec);
        end
    endtask

    // Note: inputs are changed on the falling clock edge so they never change
    // at the same instant the design samples them (avoids a simulation race).

    // Press the pedestrian button for half a second
    task press_ped;
        begin
            @(negedge clk) ped_btn = 1; #(SEC/2); ped_btn = 0;
        end
    endtask

    // ---------------- Checks that run all the time ----------------
    function [6:0] seg_of(input [3:0] d);
        case (d)
            4'd0: seg_of = 7'b1000000; 4'd1: seg_of = 7'b1111001;
            4'd2: seg_of = 7'b0100100; 4'd3: seg_of = 7'b0110000;
            4'd4: seg_of = 7'b0011001; 4'd5: seg_of = 7'b0010010;
            4'd6: seg_of = 7'b0000010; 4'd7: seg_of = 7'b1111000;
            4'd8: seg_of = 7'b0000000; 4'd9: seg_of = 7'b0010000;
            default: seg_of = 7'b1111111;
        endcase
    endfunction

    always @(negedge clk) begin
        if (!rst) begin
            if (ns_light[0] && ew_light[0])
                fail("SAFETY: both roads green");
            if (walk && !(ns_light == RED && ew_light == RED))
                fail("SAFETY: WALK while traffic can move");
            if (seg_tens !== seg_of(time_left / 10) || seg_ones !== seg_of(time_left % 10))
                fail("7-segment does not match time_left");
        end
    end

    // Narration: print every light change in plain English with a text picture
    //   t =  12 s | NS [G]  EW [R]  WALK --  | countdown 10 s | North-South cars go
    // (#1 waits until the timer has loaded the new time)
    task narrate;
        $display("  t = %5.1f s | NS %0s  EW %0s  WALK %0s | countdown %2d s | %0s",
                 $realtime / SEC_R, lamp(ns_light), lamp(ew_light), walk ? "ON" : "--",
                 time_left, meaning);
    endtask
    always @(ns_light or ew_light or walk)
        if (!rst) #1 narrate;
    always @(negedge rst) #21 narrate;             // show the lights after every reset

    // Narration for the inputs
    always @(posedge ped_btn)    $display("  t = %5.1f s | >> Pedestrian presses the button (request is remembered)", $realtime / SEC_R);
    always @(posedge emergency)  $display("  t = %5.1f s | >> Emergency switch ON", $realtime / SEC_R);
    always @(negedge emergency)  if (!rst) $display("  t = %5.1f s | >> Emergency switch OFF", $realtime / SEC_R);
    always @(posedge night_mode) $display("  t = %5.1f s | >> Night mode switch ON", $realtime / SEC_R);
    always @(negedge night_mode) if (!rst) $display("  t = %5.1f s | >> Night mode switch OFF", $realtime / SEC_R);
    always @(posedge rst)        if ($time > 0) $display("  t = %5.1f s | >> Reset pressed", $realtime / SEC_R);

    // ---------------- Test sequence ----------------
    initial begin
        $timeformat(0, 1, " s", 8);
        $dumpfile("dump.vcd"); $dumpvars(0, tb_traffic);   // EPWave waveform

        // 1. Reset
        start_test("Test 1: Reset", "T1 Reset    ");
        #(2*SEC) rst = 0;
        #20;
        if (dut.state !== 3'd0) fail("not in NS_GREEN after reset");
        expect_lights(GRN, RED, 0);
        if (time_left !== 6'd10) fail("timer not loaded with 10 s");
        end_test("Test 1: Reset");

        // 2. Normal cycle with timing
        start_test("Test 2: Normal cycle and timing", "T2 Normal   ");
        measure_state(10);                      // NS green
        expect_lights(YEL, RED, 0); measure_state(3);
        expect_lights(RED, GRN, 0); measure_state(10);
        expect_lights(RED, YEL, 0); measure_state(3);
        expect_lights(GRN, RED, 0);
        end_test("Test 2: Normal cycle and timing");

        // 3. Pedestrian request during NS green
        start_test("Test 3: Pedestrian request during NS green", "T3 Ped on NS");
        #(2*SEC) press_ped;
        wait_state(3'd1, 15);                   // NS yellow first (no sudden stop)
        expect_lights(YEL, RED, 0);
        wait_state(3'd4, 5);                    // then all red + WALK
        #20 expect_lights(RED, RED, 1);
        measure_state(8);
        expect_lights(RED, GRN, 0);             // EW gets its turn next
        end_test("Test 3: Pedestrian request during NS green");

        // 4. Pedestrian request during EW green
        start_test("Test 4: Pedestrian request during EW green", "T4 Ped on EW");
        #(2*SEC) press_ped;
        wait_state(3'd5, 15);
        #20 expect_lights(RED, RED, 1);
        measure_state(8);
        expect_lights(GRN, RED, 0);             // back to NS green
        end_test("Test 4: Pedestrian request during EW green");

        // 5. Emergency override
        start_test("Test 5: Emergency override", "T5 Emergency");
        #(3*SEC); @(negedge clk) emergency = 1;
        #20 expect_lights(RED, RED, 0);         // all red almost at once
        #(5*SEC) expect_lights(RED, RED, 0);    // and it stays red
        @(negedge clk) emergency = 0;
        #20 expect_lights(GRN, RED, 0);
        if (time_left !== 6'd10) fail("timer not reloaded after emergency");
        end_test("Test 5: Emergency override");

        // 6. Night mode
        start_test("Test 6: Night mode blinking yellow", "T6 Night    ");
        #(2*SEC); @(negedge clk) night_mode = 1;
        wait_state(3'd7, 1);
        @(posedge dut.blink); #20 expect_lights(YEL, YEL, 0);
        @(negedge dut.blink); #20 expect_lights(OFF, OFF, 0);
        @(posedge dut.blink); #20 expect_lights(YEL, YEL, 0);
        @(negedge clk) night_mode = 0;
        #20 expect_lights(GRN, RED, 0);
        end_test("Test 6: Night mode blinking yellow");

        // 7. Priority: emergency beats night mode
        start_test("Test 7: Emergency has priority over night mode", "T7 Priority ");
        @(negedge clk) night_mode = 1; #(2*SEC);
        @(negedge clk) emergency = 1;
        #20 if (dut.state !== 3'd6) fail("emergency did not override night mode");
        expect_lights(RED, RED, 0);
        #(2*SEC); @(negedge clk) emergency = 0;
        #20 if (dut.state !== 3'd7) fail("did not return to night mode");
        @(negedge clk) night_mode = 0;
        #(SEC) expect_lights(GRN, RED, 0);
        end_test("Test 7: Emergency has priority over night mode");

        // 8. Reset in the middle of the cycle
        start_test("Test 8: Reset mid-cycle", "T8 Reset    ");
        wait_state(3'd2, 20);                   // wait for EW green
        #(3*SEC); @(negedge clk) rst = 1;
        #(SEC)  rst = 0;
        #20 expect_lights(GRN, RED, 0);
        if (time_left !== 6'd10) fail("timer not reset to 10 s");
        end_test("Test 8: Reset mid-cycle");

        #(5*SEC);
        $display("");
        if (errors == 0) $display("##### ALL TESTS PASSED #####");
        else             $display("##### %0d ERRORS FOUND #####", errors);
        $finish;
    end
endmodule
