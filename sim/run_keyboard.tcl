quit -sim
vlib work
vlog ../src/keyboard_decoder.v tb_keyboard_decoder.v
vsim work.tb_keyboard_decoder
add wave -radix hex /tb_keyboard_decoder/*
run 500 ns
