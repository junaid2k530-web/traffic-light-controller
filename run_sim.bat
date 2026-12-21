@echo off
REM run_sim.bat : compiles the design and opens the Vivado simulator with the waveform.
REM Double-click this file. Use it if "Run Behavioral Simulation" in Vivado fails
REM with "Spawn failed: Broken pipe" (a Vivado 2018.2 problem on this PC).
set XIL=C:\Xilinx\Vivado\2018.2\bin
cd /d "%~dp0"
if not exist sim_run mkdir sim_run
cd sim_run
call "%XIL%\xvlog.bat" ..\src\clock_divider.v ..\src\timer.v ..\src\traffic_fsm.v ..\src\seven_seg.v ..\src\top.v ..\sim\tb_traffic.v
if errorlevel 1 goto FAIL
call "%XIL%\xelab.bat" tb_traffic -s tb_sim -debug typical
if errorlevel 1 goto FAIL
call "%XIL%\xsim.bat" tb_sim -gui -tclbatch ../sim/waves.tcl
goto END
:FAIL
echo Compile failed - see the messages above.
pause
:END
