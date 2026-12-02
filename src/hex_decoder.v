// 7-segment hex decoder (active low)
module hex_decoder (
  hex_digit,
  segments
);

  input wire [3:0] hex_digit;
  output wire [6:0] segments;

  wire c3 = hex_digit[3];
  wire c2 = hex_digit[2];
  wire c1 = hex_digit[1];
  wire c0 = hex_digit[0];

  assign segments[0] = (~c3 & ~c2 & ~c1 & c0) | (~c3 & c2 & ~c1 & ~c0) | (c3 & ~c2 & c1 & c0) | (c3 & c2 & ~c1 & c0);
  assign segments[1] = (~c3 & c2 & ~c1 & c0) | (c2 & c1 & ~c0) | (c3 & c1 & c0) | (c3 & c2 & ~c0);
  assign segments[2] = (~c3 & ~c2 & c1 & ~c0) | (c3 & c2 & ~c0) | (c3 & c2 & c1);
  assign segments[3] = (~c2 & ~c1 & c0) | (~c3 & c2 & ~c1 & ~c0) | (c2 & c1 & c0) | (c3 & ~c2 & c1 & ~c0);
  assign segments[4] = (~c3 & c0) | (~c3 & c2 & ~c1) | (~c2 & ~c1 & c0);
  assign segments[5] = (~c3 & ~c2 & c0) | (~c3 & ~c2 & c1) | (~c3 & c1 & c0) | (c3 & c2 & ~c1 & c0);
  assign segments[6] = (~c3 & ~c2 & ~c1) | (~c3 & c2 & c1 & c0) | (c3 & c2 & ~c1 & ~c0);

endmodule
