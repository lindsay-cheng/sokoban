quit -sim
vlib work
if {[file exists mif]} { file delete -force -- mif }
file copy ../mif .
vlog +define+SIMULATION ../src/map_ram.v ../src/level1_rom.v ../src/game_fsm.v tb_game_fsm.v
vsim work.tb_game_fsm
add wave -radix hex /tb_game_fsm/*
run 50000 ns
