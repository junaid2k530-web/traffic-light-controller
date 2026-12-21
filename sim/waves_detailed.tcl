# waves_detailed.tcl : the full waveform (used by run_sim_detailed.bat).
# Groups, coloured lamps, 7-segment patterns, internal request flag, test markers.

# ---- What is happening ----
add_wave_divider "WHAT IS HAPPENING"
add_wave /tb_traffic/test_name  -name "Test running"      -radix ascii -color white
add_wave /tb_traffic/state_name -name "FSM state"         -radix ascii -color cyan
add_wave /tb_traffic/wave_note  -name "Meaning"           -radix ascii -color cyan

# ---- Inputs ----
add_wave_divider "INPUTS (buttons and switches)"
add_wave /tb_traffic/rst        -name "Reset button"       -color orange
add_wave /tb_traffic/ped_btn    -name "Pedestrian button"  -color orange
add_wave /tb_traffic/emergency  -name "Emergency switch"   -color orange
add_wave /tb_traffic/night_mode -name "Night mode switch"  -color orange

# ---- North-South light ----
add_wave_divider "NORTH-SOUTH LIGHT"
add_wave /tb_traffic/NS_RED     -name "NS red"     -color red
add_wave /tb_traffic/NS_YELLOW  -name "NS yellow"  -color yellow
add_wave /tb_traffic/NS_GREEN   -name "NS green"   -color green

# ---- East-West light ----
add_wave_divider "EAST-WEST LIGHT"
add_wave /tb_traffic/EW_RED     -name "EW red"     -color red
add_wave /tb_traffic/EW_YELLOW  -name "EW yellow"  -color yellow
add_wave /tb_traffic/EW_GREEN   -name "EW green"   -color green

# ---- Pedestrian ----
add_wave_divider "PEDESTRIAN"
add_wave /tb_traffic/WALK       -name "WALK light" -color white
add_wave /tb_traffic/dut/u_fsm/ped_pending -name "Request remembered" -color gray

# ---- Countdown ----
add_wave_divider "COUNTDOWN (7-segment display)"
add_wave /tb_traffic/time_left  -name "Seconds left" -radix unsigned -color magenta
add_wave /tb_traffic/seg_tens   -name "7-seg tens pattern" -radix bin -color gray
add_wave /tb_traffic/seg_ones   -name "7-seg ones pattern" -radix bin -color gray

run all

# ---- One marker at the start of each test (times in the console "starts at") ----
add_wave_marker -name "T1 Reset"            0ms
add_wave_marker -name "T2 Normal cycle"     2200ms
add_wave_marker -name "T3 Pedestrian (NS)"  28200ms
add_wave_marker -name "T4 Pedestrian (EW)"  49200ms
add_wave_marker -name "T5 Emergency"        70200ms
add_wave_marker -name "T6 Night mode"       78600ms
add_wave_marker -name "T7 Priority"         83500ms
add_wave_marker -name "T8 Reset mid-cycle"  88900ms
