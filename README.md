# sokoban

tile codes: 000 floor, 001 wall, 010 goal, 011 box, 100 box_goal, 101 player, 110 player_goal
ram addr = {y[2:0], x[2:0]}

milestone 1:
- jeong: mif/level1.mif, src/game_fsm.v, sim/tb_game_fsm.v
- lindsay: src/keyboard_decoder.v, src/vga_renderer.v, src/sokoban_top.v, sim/tb_keyboard_decoder.v, sim/tb_vga_renderer.v
