# create_project.tcl : rebuilds the Vivado project from the source files.
# Run from this folder:  vivado -mode batch -source create_project.tcl
set p [file normalize [file dirname [info script]]]
create_project traffic_light_controller $p/vivado -part xc7a35tcpg236-1 -force
set_property target_language Verilog [current_project]
add_files [glob $p/src/*.v]
add_files -fileset sim_1 $p/sim/tb_traffic.v
set_property top top [current_fileset]
set_property top tb_traffic [get_filesets sim_1]
set_property -name {xsim.simulate.runtime} -value {all} -objects [get_filesets sim_1]
set_property -name {xsim.simulate.custom_tcl} -value $p/sim/waves.tcl -objects [get_filesets sim_1]
update_compile_order -fileset sources_1
update_compile_order -fileset sim_1

# RTL schematic as a PDF for the report
synth_design -rtl -name rtl_1 -top top
write_schematic -force -format pdf -orientation landscape $p/docs/schematics/rtl_schematic_top.pdf
close_project
