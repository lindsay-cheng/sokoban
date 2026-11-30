// overlays menu text and level clear banner onto sprite_color
module vga_overlay (
  menu_active,
  selected_lvl,
  level_won,
  vga_x,
  vga_y,
  sprite_color,
  vga_color
);

  input wire menu_active;
  input wire [2:0] selected_lvl;
  input wire level_won;
  input wire [7:0] vga_x;
  input wire [6:0] vga_y;
  input wire [5:0] sprite_color;
  output wire [5:0] vga_color;

  // 3x5 bitmap font
  function glyph_px;
    input [3:0] ch;
    input [1:0] gx;
    input [2:0] gy;
    reg [14:0] bits;
    begin
      case (ch)
        4'd0:  bits = 15'b111_100_111_001_111;
        4'd1:  bits = 15'b111_101_101_101_111;
        4'd2:  bits = 15'b101_101_110_101_101;
        4'd3:  bits = 15'b110_101_110_101_110;
        4'd4:  bits = 15'b010_101_111_101_101;
        4'd5:  bits = 15'b101_111_111_111_101;
        4'd6:  bits = 15'b100_100_100_100_111;
        4'd7:  bits = 15'b101_101_101_101_010;
        4'd8:  bits = 15'b111_100_100_100_111;
        4'd9:  bits = 15'b111_100_110_100_111;
        4'd10: bits = 15'b110_101_110_101_101;
        4'd11: bits = 15'b010_110_010_010_111;
        4'd12: bits = 15'b111_001_111_100_111;
        4'd13: bits = 15'b111_001_111_001_111;
        4'd14: bits = 15'b101_101_111_001_001;
        4'd15: bits = 15'b111_100_111_001_111;
        default: bits = 15'd0;
      endcase
      glyph_px = bits[(4 - gy) * 3 + (2 - gx)];
    end
  endfunction

  reg [5:0] overlay_color;
  reg overlay_on;
  reg [3:0] ch_code;
  reg [2:0] row_idx;
  reg [6:0] row_y0;
  reg [7:0] dx_ch;
  reg [6:0] dy_ch;

  always @(*)
  begin
    overlay_on = 1'b0;
    overlay_color = sprite_color;
    ch_code = 4'd0;
    row_idx = 3'd0;
    row_y0 = 7'd0;
    dx_ch = 8'd0;
    dy_ch = 7'd0;

    if (menu_active)
    begin
      if (vga_y >= 7'd14 && vga_y <= 7'd23 && vga_x >= 8'd52 && vga_x <= 8'd107)
      begin
        dx_ch = vga_x - 8'd52;
        dy_ch = vga_y - 7'd14;
        if (dx_ch[2:0] < 3'd6)
        begin
          case (dx_ch[5:3])
            3'd0: ch_code = 4'd0;
            3'd1: ch_code = 4'd1;
            3'd2: ch_code = 4'd2;
            3'd3: ch_code = 4'd1;
            3'd4: ch_code = 4'd3;
            3'd5: ch_code = 4'd4;
            3'd6: ch_code = 4'd5;
            default: ch_code = 4'd0;
          endcase
          if (glyph_px(ch_code, dx_ch[2:1], dy_ch[3:1]))
          begin
            overlay_on = 1'b1;
            overlay_color = 6'b010000;
          end
        end
      end
      else if (vga_y >= 7'd36 && vga_y <= 7'd95 && vga_x >= 8'd60 && vga_x <= 8'd107)
      begin
        if (vga_y < 7'd48)      begin row_idx = 3'd0; row_y0 = 7'd36; end
        else if (vga_y < 7'd60) begin row_idx = 3'd1; row_y0 = 7'd48; end
        else if (vga_y < 7'd72) begin row_idx = 3'd2; row_y0 = 7'd60; end
        else if (vga_y < 7'd84) begin row_idx = 3'd3; row_y0 = 7'd72; end
        else                    begin row_idx = 3'd4; row_y0 = 7'd84; end

        if (row_idx == selected_lvl)
        begin
          overlay_on = 1'b1;
          overlay_color = 6'b010000;
        end

        dy_ch = vga_y - row_y0;
        if (dy_ch >= 7'd1 && dy_ch <= 7'd10 && vga_x >= 8'd64 && vga_x <= 8'd103)
        begin
          dx_ch = vga_x - 8'd64;
          dy_ch = dy_ch - 7'd1;
          if (dx_ch[2:0] < 3'd6 && dx_ch[5:3] != 3'd3)
          begin
            case (dx_ch[5:3])
              3'd0: ch_code = 4'd6;
              3'd1: ch_code = 4'd7;
              3'd2: ch_code = 4'd6;
              3'd4: ch_code = 4'd11 + {1'b0, row_idx};
              default: ch_code = 4'd6;
            endcase
            if (glyph_px(ch_code, dx_ch[2:1], dy_ch[3:1]))
            begin
              overlay_on = 1'b1;
              overlay_color = (row_idx == selected_lvl) ? 6'b111111 : 6'b010000;
            end
          end
        end
      end
    end
    else if (level_won && vga_x >= 8'd44 && vga_x <= 8'd115 && vga_y >= 7'd48 && vga_y <= 7'd71)
    begin
      overlay_on = 1'b1;
      if (vga_x <= 8'd45 || vga_x >= 8'd114 || vga_y <= 7'd49 || vga_y >= 7'd70)
        overlay_color = 6'b010000;
      else
      begin
        overlay_color = 6'b111110;
        if (vga_x >= 8'd60 && vga_x <= 8'd99 && vga_y >= 7'd55 && vga_y <= 7'd64)
        begin
          dx_ch = vga_x - 8'd60;
          dy_ch = vga_y - 7'd55;
          if (dx_ch[2:0] < 3'd6)
          begin
            case (dx_ch[5:3])
              3'd0: ch_code = 4'd8;
              3'd1: ch_code = 4'd6;
              3'd2: ch_code = 4'd9;
              3'd3: ch_code = 4'd4;
              3'd4: ch_code = 4'd10;
              default: ch_code = 4'd8;
            endcase
            if (glyph_px(ch_code, dx_ch[2:1], dy_ch[3:1]))
              overlay_color = 6'b001000;
          end
        end
      end
    end
  end

  assign vga_color = overlay_on ? overlay_color : sprite_color;

endmodule
