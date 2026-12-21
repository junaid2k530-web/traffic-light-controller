# Traffic Light Controller (Verilog)

[![simulation](https://github.com/junaid2k530-web/traffic-light-controller/actions/workflows/sim.yml/badge.svg)](https://github.com/junaid2k530-web/traffic-light-controller/actions/workflows/sim.yml)

A Moore finite-state machine that runs a two-road junction (North-South and East-West) with a pedestrian crossing, an emergency override, a night mode and a two-digit 7-segment countdown. Written in behavioral Verilog and verified in simulation with a self-checking testbench (8 tests, all passing).

Built as the Project-Based Learning assignment for **Digital Logic Design (CE221 / CE221-L)** at Ghulam Ishaq Khan Institute, Fall 2026.

**Authors:** Muhammad Ibrahim Farrukh and Muhammad Junaid Faisal Khan

## Features

| Input | Behavior |
| --- | --- |
| *(none)* | Normal cycle: NS green 10 s, NS yellow 3 s, EW green 10 s, EW yellow 3 s |
| `ped_btn` | Press is latched; after the current yellow, both roads go red and WALK is on for 8 s |
| `emergency` | All red immediately, for as long as the switch is on |
| `night_mode` | Both roads blink yellow (1 s on, 1 s off) |
| `rst` | Synchronous, active high; restarts at NS green |

Priority when several inputs are active: **emergency > night mode > pedestrian > normal cycle**.

The countdown (`time_left`, 0 to 63 s) is also decoded onto two active-low 7-segment digits.

## Architecture

<p align="center"><img src="docs/images/block_diagram.png" width="480" alt="Block diagram"></p>

| Module | File | Job |
| --- | --- | --- |
| `top` | [src/top.v](src/top.v) | Wires everything together; holds the night-mode blink register |
| `clock_divider` | [src/clock_divider.v](src/clock_divider.v) | 100 MHz clock to a one-cycle 1 Hz `tick` (`DIV` is a parameter) |
| `timer` | [src/timer.v](src/timer.v) | Loadable down-counter; raises `done` at 0 |
| `traffic_fsm` | [src/traffic_fsm.v](src/traffic_fsm.v) | 8-state Moore FSM: next-state logic, timer control, light outputs |
| `seven_seg` | [src/seven_seg.v](src/seven_seg.v) | Seconds left to two 7-segment patterns |

### State machine

![FSM state diagram](docs/images/fsm.png)

Eight states in a 3-bit register: `NS_GREEN`, `NS_YELLOW`, `EW_GREEN`, `EW_YELLOW`, `PED_A`, `PED_B`, `EMERG`, `NIGHT`. Light outputs depend only on the current state (Moore), and the FSM reloads the timer every time the state changes.

## Verification

[sim/tb_traffic.v](sim/tb_traffic.v) sets `DIV = 10` so one simulated "second" is 10 clock cycles, drives the inputs, and checks every output automatically, printing `PASS` or `FAIL` per test.

| # | Test | Result |
| --- | --- | --- |
| T1 | Power-on reset | PASS |
| T2 | Normal cycle and timing (10/3/10/3 s) | PASS |
| T3 | Pedestrian request during NS green | PASS |
| T4 | Pedestrian request during EW green | PASS |
| T5 | Emergency override | PASS |
| T6 | Night mode blinking yellow | PASS |
| T7 | Emergency has priority over night mode | PASS |
| T8 | Reset mid-cycle | PASS |

![Waveforms for T1 to T4](docs/images/tests_t1_t4.png)
![Waveforms for T5 to T8](docs/images/tests_t5_t8.png)

Full run in the Vivado simulator:

![Vivado full run](docs/images/vivado_full_run.png)

## Running it

### Icarus Verilog (any OS, free)

```sh
make            # compiles src/ + sim/tb_traffic.v and runs it
```

Expect `##### ALL TESTS PASSED #####` at the end. The same check runs on every push through GitHub Actions.

### Vivado (2018.2 tested)

```sh
vivado -mode batch -source create_project.tcl   # rebuilds the project in ./vivado
```

Then open `vivado/traffic_light_controller.xpr` and run Behavioral Simulation. If that fails with "Spawn failed: Broken pipe", double-click `run_sim.bat` (or `run_sim_detailed.bat` for the expanded waveform view). Edit the `XIL` path in the `.bat` files if Vivado is installed somewhere other than `C:\Xilinx\Vivado\2018.2`.

### EDA Playground

[eda_playground/](eda_playground) has the whole design in one `design.sv` and the testbench in `testbench.sv`. Paste both into [edaplayground.com](https://www.edaplayground.com) and run with Icarus Verilog.

## Synthesis

Elaborated and synthesized for an Artix-7 `xc7a35tcpg236-1` (Basys 3 part) as a resource check. It is a simulation project: there is no constraints file and it has not been run on a board.

| Resource | Used | Available |
| --- | --- | --- |
| Slice LUTs | 55 | 20,800 (0.26%) |
| Flip-flops | 40 | 41,600 (0.10%) |

Full reports are in [docs/vivado_reports/](docs/vivado_reports) and RTL schematics in [docs/schematics/](docs/schematics).

## Design limits

These are deliberate simplifications, discussed in Section IV of the report:

- Emergency goes straight to all red, with no yellow first.
- After emergency or night mode the cycle restarts at NS green.
- Inputs are not synchronized or debounced (fine in simulation, needed on real hardware).
- A pedestrian may wait up to 13 s (the rest of green plus yellow) before WALK.

## Repository layout

```
src/              design modules
sim/              testbench and Vivado waveform scripts
eda_playground/   single-file version for EDA Playground
docs/             IEEE report (PDF), figures, schematics, utilization reports
create_project.tcl, run_sim*.bat   Vivado build and simulation helpers
Makefile          Icarus Verilog simulation
```

## Report

The full write-up is [docs/Traffic_Light_Controller_IEEE_Report.pdf](docs/Traffic_Light_Controller_IEEE_Report.pdf) (IEEE conference format).

## Acknowledgments

Prof. Dr. Qadeer Ul Hasan (theory) and Engr. Irfanullah (lab), CE221 / CE221-L, GIK Institute.
