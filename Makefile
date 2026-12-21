# Open-source simulation with Icarus Verilog (no Vivado needed).
#   make        compile and run the self-checking testbench
#   make clean  remove build output
SRC = src/clock_divider.v src/timer.v src/traffic_fsm.v src/seven_seg.v src/top.v
TB  = sim/tb_traffic.v

all: sim

build/tb: $(SRC) $(TB)
	@mkdir -p build
	iverilog -g2012 -o $@ $(SRC) $(TB)

sim: build/tb
	cd build && vvp tb | tee sim.log
	@grep -q "ALL TESTS PASSED" build/sim.log

clean:
	rm -rf build

.PHONY: all sim clean
