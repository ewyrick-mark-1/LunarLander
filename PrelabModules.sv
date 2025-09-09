//PRELAB MODULES

module fa (
  input logic a, b, ci,
  output logic s, co
);
  assign s = a^b^ci;
  assign co =  (a & b) | (b & ci) | (a & ci);

endmodule

module fa4 (
  input logic [3:0] a, b, 
  input logic ci,
  output logic [3:0] s, 
  output logic co
);
  logic c1, c2, c3;
  fa f0(.a(a[0]), .b(b[0]), .ci(ci), .s(s[0]), .co(c1));
  fa f1(.a(a[1]), .b(b[1]), .ci(c1), .s(s[1]), .co(c2));
  fa f2(.a(a[2]), .b(b[2]), .ci(c2), .s(s[2]), .co(c3));
  fa f3(.a(a[3]), .b(b[3]), .ci(c3), .s(s[3]), .co(co));

endmodule

module bcdadd1 (
  input logic [3:0] a, b, 
  input logic ci,
  output logic [3:0] s, 
  output logic co
);
  logic c0; 
  logic [3:0] s0;
  fa4 f0(.a(a), .b(b), .ci(ci), .s(s0), .co(c0));
  assign co = ((s0[3]&s0[2]) | (s0[3] & s0[1]) | c0);
  fa4 f1(.a(s0), .b({1'b0, co, co, 1'b0}), .ci(1'b0), .s(s[3:0]), .co());

endmodule

module bcdadd4 (
  input logic [15:0] a, b, 
  input logic ci,
  output logic [15:0] s, 
  output logic co
);

  logic c1, c2, c3;
  bcdadd1 ba0(.a(a[3:0]), .b(b[3:0]), .ci(ci), .s(s[3:0]), .co(c1));
  bcdadd1 ba1(.a(a[7:4]), .b(b[7:4]), .ci(c1), .s(s[7:4]), .co(c2));
  bcdadd1 ba2(.a(a[11:8]), .b(b[11:8]), .ci(c2), .s(s[11:8]), .co(c3));
  bcdadd1 ba3(.a(a[15:12]), .b(b[15:12]), .ci(c3), .s(s[15:12]), .co(co));

endmodule

module bcd9comp1(
  input logic [3:0] in,
  output logic [3:0] out
);

  always_comb begin
    case (in)
      4'b0000: out = 4'b1001;
      4'b0001: out = 4'b1000;
      4'b0010: out = 4'b0111;
      4'b0011: out = 4'b0110;
      4'b0100: out = 4'b0101;
      4'b0101: out = 4'b0100;
      4'b0110: out = 4'b0011;
      4'b0111: out = 4'b0010;
      4'b1000: out = 4'b0001;
      4'b1001: out = 4'b0000;
      default: out = 4'b0000;
    endcase
  end


endmodule 


module bcdaddsub4(
  input logic [15:0] a, b,
  input logic op,
  output logic [15:0] s
);
  logic [15:0] b_new;
  logic [3:0] b0_comp, b1_comp, b2_comp, b3_comp;

  bcd9comp1 c0(.in(b[3:0]), .out(b0_comp));
  bcd9comp1 c1(.in(b[7:4]), .out(b1_comp));
  bcd9comp1 c2(.in(b[11:8]), .out(b2_comp));
  bcd9comp1 c3(.in(b[15:12]), .out(b3_comp));



  always_comb begin
    b_new[3:0] = op ? b0_comp : b[3:0];
    b_new[7:4] = op ? b1_comp : b[7:4];
    b_new[11:8] = op ? b2_comp : b[11:8];
    b_new[15:12] = op ? b3_comp : b[15:12];
  end

  bcdadd4 b4_0(.a(a), .b(b_new), .ci(op), .s(s), .co());

  endmodule

  
