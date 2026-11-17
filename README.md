# Sokoban FPGA Implementation (ECE241)

Hardware Sokoban puzzle on the DE1-SoC FPGA (`8x8` grid, `12x12` tiles on `160x120` VGA).

## Shared Hardware Contract (Do Not Rename Ports Without Syncing)

### 1. Tile Encoding (3-bit)
| Code | Binary | Name |
| :--- | :--- | :--- |
| `0` | `3'b000` | `TILE_FLOOR` |
| `1` | `3'b001` | `TILE_WALL` |
| `2` | `3'b010` | `TILE_GOAL` |
| `3` | `3'b011` | `TILE_BOX` |
| `4` | `3'b100` | `TILE_BOX_GOAL` |
| `5` | `3'b101` | `TILE_PLAYER` |
| `6` | `3'b110` | `TILE_PLAYER_GOAL` |

### 2. Map RAM Addressing
- `8x8` grid = 64 words x 3 bits (`Address = {y[2:0], x[2:0]}`).
- Initialized from `mif/level1.mif`.

### 3. Module Ownership
- **Jeong:** `src/map_ram.v`, `mif/level1.mif`, `src/game_fsm.v`, `sim/tb_game_fsm.v`
- **Lindsay:** `src/keyboard_decoder.v`, `src/vga_renderer.v`, `src/sokoban_top.v`, `sim/tb_keyboard_decoder.v`, `sim/tb_vga_renderer.v`
- **Shared helpers:** `src/hex7seg.v`, `vga_adapter/` (DE1-SoC), `sim/desim_vga_adapter/` (DESim)

## Missing Course File Note
`PS2_Controller.v` (from `ps2.pdf`) is not in the local `ece241 project extra info` folder yet. Download it from Quercus before Milestone 2 on-board PS/2 testing (or use the `vga_demo.v` shift-register receiver).
