quit -sim
vlib work
if {[file exists mif]} { file delete -force -- mif }
file copy ../mif .
vlog +define+SIMULATION ../src/map_ram.v ../src/level1_rom.v ../src/sprite_rom.v ../src/keyboard_decoder.v ../src/game_fsm.v ../src/vga_overlay.v ../src/vga_renderer.v ../ip/vga_adapter/vga_adapter.v ../ip/vga_adapter/vga_address_translator.v ../ip/vga_adapter/vga_controller.v ../ip/vga_adapter/vga_pll.v tb_sokoban_m2.v
vsim -L altera_mf_ver work.tb_sokoban_m2
add wave -radix hex /tb_sokoban_m2/*
run 20000000 ns
