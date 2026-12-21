# waves.tcl : the SIMPLE waveform used by run_sim.bat for the demo.
# Only what a person needs: which test, which state, each lamp,
# and the buttons. One row = one lamp. High (filled colour) = lamp ON.
# No clock and no countdown bus: they change so often they look like zigzag noise.
# The countdown is printed in the Tcl Console narration instead.
# For the full view with internal signals, use run_sim_detailed.bat.

add_wave_divider "STATE (the box shows which state the controller is in)"
add_wave /tb_traffic/state_name -name "State" -radix ascii -color cyan
add_wave /tb_traffic/test_name  -name "Test"  -radix ascii -color white

add_wave_divider "NORTH-SOUTH ROAD  (high = lamp ON)"
add_wave /tb_traffic/NS_RED     -name "NS red"     -color red
add_wave /tb_traffic/NS_YELLOW  -name "NS yellow"  -color yellow
add_wave /tb_traffic/NS_GREEN   -name "NS green"   -color green

add_wave_divider "EAST-WEST ROAD  (high = lamp ON)"
add_wave /tb_traffic/EW_RED     -name "EW red"     -color red
add_wave /tb_traffic/EW_YELLOW  -name "EW yellow"  -color yellow
add_wave /tb_traffic/EW_GREEN   -name "EW green"   -color green

add_wave_divider "PEDESTRIAN"
add_wave /tb_traffic/WALK       -name "WALK"       -color white


add_wave_divider "BUTTONS AND SWITCHES  (high = pressed / ON)"
add_wave /tb_traffic/ped_btn    -name "Pedestrian button" -color orange
add_wave /tb_traffic/emergency  -name "Emergency switch"  -color orange
add_wave /tb_traffic/night_mode -name "Night switch"      -color orange
add_wave /tb_traffic/rst        -name "Reset"             -color orange

run all

# One marker at the start of each test
add_wave_marker -name "T1 Reset"            0ms
add_wave_marker -name "T2 Normal cycle"     2200ms
add_wave_marker -name "T3 Pedestrian (NS)"  28200ms
add_wave_marker -name "T4 Pedestrian (EW)"  49200ms
add_wave_marker -name "T5 Emergency"        70200ms
add_wave_marker -name "T6 Night mode"       78600ms
add_wave_marker -name "T7 Priority"         83500ms
add_wave_marker -name "T8 Reset mid-cycle"  88900ms
