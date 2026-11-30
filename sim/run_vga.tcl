quit -sim
vlib work
if {[file exists mif]} { file delete -force -- mif }
file copy ../mif .
vlog +define+SIMULATION ../src/map_ram.v ../src/sprite_rom.v ../src/vga_overlay.v ../src/vga_renderer.v tb_vga_renderer.v
vsim -L altera_mf_ver work.tb_vga_renderer
add wave -radix hex /tb_vga_renderer/*
run 400000 ns
