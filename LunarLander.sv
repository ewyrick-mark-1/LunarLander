`default_nettype none
// Empty top module

module top (
  // I/O ports
  input  logic hz100, reset,
  input  logic [20:0] pb,
  output logic [7:0] left, right,
         ss7, ss6, ss5, ss4, ss3, ss2, ss1, ss0,
  output logic red, green, blue,

  // UART ports
  output logic [7:0] txdata,
  input  logic [7:0] rxdata,
  output logic txclk, rxclk,
  input  logic txready, rxready
);
  lunarlander ll(.hz100(hz100), .reset(reset), .in(pb[19:0]), .ss7(ss7), .ss6(ss6), .ss5(ss5), .ss3(ss3), .ss2(ss2), .ss1(ss1), .ss0(ss0), .red(red), .green(green));
  
endmodule

module lunarlander #(
  parameter FUEL=16'h800,
  parameter ALTITUDE=16'h4500,
  parameter VELOCITY=16'h0,
  parameter THRUST=16'h5,
  parameter GRAVITY=16'h5
)(
  input logic hz100, reset,
  input logic [19:0] in,
  output logic [7:0] ss7, ss6, ss5, 
  output logic [7:0] ss3, ss2, ss1, ss0,
  output logic red, green
);

  
  
  logic [15:0] alt, vel, fuel, thrust;
  logic [15:0] alt_n, vel_n, fuel_n, thrust_n;
  logic land, crash, wen;

  logic [3:0] disp_ctrl;
  //assign disp_ctrl = in[19:16];
  
  
  logic keyclk, clk;
  logic [4:0] keyout;

  keysync km1 (
    .keyin(in),
    .clk(hz100),
    .rst(reset),
    .keyout(keyout),
    .keyclk(keyclk)
  );

  clock_psc psc1 (
    .clk(hz100),
    .rst(reset),
    .lim(8'd24),
    .hzX(clk)
  );

  ll_memory #(
    .FUEL(FUEL),
    .ALTITUDE(ALTITUDE),
    .VELOCITY(VELOCITY),
    .THRUST(THRUST)
  ) memry (
    .clk(clk), .rst(reset), .wen(wen), .alt_n(alt_n), .vel_n(vel_n), .fuel_n(fuel_n), .thrust_n(thrust_n),
   
    .alt(alt), .vel(vel), .fuel(fuel), .thrust(thrust)
   
  );

  ll_alu #(
    .GRAVITY(GRAVITY)
  ) alu (
    .alt(alt),
    .fuel(fuel),
    .thrust(thrust),
    .vel(vel),
    .alt_n(alt_n),
    .vel_n(vel_n),
    .fuel_n(fuel_n)
  );

  ll_control control(
    .clk(clk),
    .rst(reset),
    .alt(alt),
    .vel(vel),
    .crash(crash),
    .land(land),
    .wen(wen)
  );

  
  

  ll_display display (
    .clk(keyclk), .rst(reset),
    .land(land), .crash(crash),
    .disp_ctrl(disp_ctrl),
    .alt(alt), .vel(vel), .fuel(fuel), .thrust(thrust),
    .ss5(ss5), .ss6(ss6), .ss7(ss7),
    .ss0(ss0), .ss1(ss1), .ss2(ss2), .ss3(ss3),
    .red(red), .green(green)
  );

  //thrust logic
  always_ff @(posedge keyclk) begin
    if(keyout <= 5'd9) begin 
      thrust_n <= {12'b0, keyout[3:0]};
    end else begin
      //thrust_n <= thrust;
    end

    
  end

  always_comb begin
    disp_ctrl =  {(keyout == 5'd19), 
                  (keyout == 5'd18), 
                  (keyout == 5'd17), 
                  (keyout == 5'd16)};
  end

  
endmodule


module ll_display #(
  parameter ALT = 24'b01110111_00111000_01111000,
  parameter VEL = 24'b00111110_01111001_00111000,
  parameter GAS = 24'b01101111_01110111_01101101,
  parameter THR = 24'b01111000_01110110_01010000
)(
  input logic clk, rst, land, crash,
  input logic [3:0] disp_ctrl,
  input logic [15:0]alt, vel, fuel, thrust,
  output logic [7:0] ss5, ss6, ss7,
  output logic [7:0] ss0, ss1, ss2, ss3,
  output logic red, green

);
  
//logic [3:0] disp_ctrl_hold;
  
  
  //clocked register
  
  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      {ss7, ss6, ss5} <= ALT; // default to ALT\
      green = 1'b0;
      red = 1'b0;
    end else  begin
      case (disp_ctrl)

      4'b1000: begin//rst/alt
        {ss7, ss6, ss5} <= ALT;
      end
      4'b0100: begin            //velocity
        {ss7, ss6, ss5} <= VEL;
      end
      4'b0010: begin            //fuel
        {ss7, ss6, ss5} <= GAS;
      end
      4'b0001: begin            //thrust
        {ss7, ss6, ss5} <= THR;
      end
      default: begin            //default
        
      end
    endcase
    end


  end
   
   
  logic negative_flag; 
  logic [15:0] temp_val;     // BCD digits
  logic [15:0] vel_flip;
  logic [23:0] label;            // 3-letter display

  bcdaddsub4 flip_sign (
        .a(16'h0000),       // Add 0
        .b(vel),
        .op(1'b1),
        .s(vel_flip) 
    );

  always_comb begin
    
    negative_flag = 1'b0;
    case({ss7, ss6, ss5})
      ALT: begin
        temp_val = alt;
        negative_flag = 1'b0;
      end
      VEL: begin
        if(vel > 16'h8000)begin
          temp_val = vel_flip;
          negative_flag = 1'b1;
        end
        else begin
          temp_val = vel;
          negative_flag = 1'b0;
        end
      end
      GAS: begin
        temp_val = fuel;
        negative_flag = 1'b0;
      end
      THR: begin
        temp_val = thrust;
        negative_flag = 1'b0;
      end
      default: begin
        temp_val = 16'b0000000000000000;
        negative_flag = 1'b0;
      end
    endcase

    en3 = (temp_val[15:12] != 4'h0 ) ? 1'b1 : 1'b0; 
    en2 = (temp_val[11:8] != 4'h0 || en3);  
    en1 = (temp_val[7:4] != 4'h0 || en2);
   

  end
   

  logic [6:0] ss3_temp;
  
  assign green = land;
  assign red = crash;

  logic en3, en2, en1, en0;

  
 //logic ss_bus
  ssdec ss_digit3 (.in(temp_val[15:12]), .enable(en3), .out(ss3_temp[6:0]));
  ssdec ss_digit2 (.in(temp_val[11:8]), .enable(en2), .out(ss2[6:0]));    
  ssdec ss_digit1 (.in(temp_val[7:4]), .enable(en1), .out(ss1[6:0]));
  ssdec ss_digit0 (.in(temp_val[3:0]), .enable(1'b1), .out(ss0[6:0]));

  assign ss3[5:0] = ss3_temp[5:0]; //overide
  assign ss3[6] = negative_flag | ss3_temp[6];

  //assign {ss7, ss6, ss5} = label;
  

endmodule



module ll_memory #(
  parameter FUEL=16'h800,
  parameter ALTITUDE=16'h4500,
  parameter VELOCITY=16'h0,
  parameter THRUST=16'h4

)(

  input logic clk, rst, wen,
  input logic [15:0] alt_n, vel_n, fuel_n, thrust_n,
  output logic [15:0] alt, vel, fuel, thrust

);



  always_ff @(posedge clk or posedge rst) begin
  
    if (rst) begin
  
      alt    <= ALTITUDE;
      vel    <= VELOCITY;
      fuel   <= FUEL;
      thrust <= THRUST;
  
    end else if (wen) begin
      alt    <= alt_n;
      vel    <= vel_n;
      fuel   <= fuel_n;
      thrust <= thrust_n;
  
    end
  
  end
   
endmodule


module ll_alu #(

  parameter GRAVITY=16'h5

)(



  input logic [15:0] alt, vel, fuel, thrust,

  output logic [15:0]alt_n, vel_n, fuel_n

);

  logic [15:0] vel_sub, vel_sub_add, vel_temp, alt_temp, fuel_temp;
  
  bcdaddsub4 alt_add(.a(alt), .b(vel), .op(1'b0), .s(alt_temp));
  
  bcdaddsub4 fuel_sub(.a(fuel), .b(thrust), .op(1'b1), .s(fuel_temp));
  
  
  
  
  
  bcdaddsub4 velS(.a(vel), .b(GRAVITY), .op(1'b1), .s(vel_sub));
  
  bcdaddsub4 velSA(.a(vel_sub), .b(thrust), .op(1'b0), .s(vel_sub_add));
  
  
  
  assign vel_temp = (fuel == 16'd0) ? vel_sub : vel_sub_add;
  
  assign alt_n = (alt_temp == 16'h0000 || alt_temp[15] == 1)? 16'h0000 : alt_temp;
  assign vel_n = (alt_temp == 16'h0000 || alt_temp[15] == 1)? 16'h0000 : vel_temp;
  assign fuel_n = (fuel_temp == 16'h0000 || fuel_temp[15] == 1)? 16'h0000 : fuel_temp;

endmodule

module ll_control(
  input logic clk, rst,
  input logic [15:0] alt, vel,
  output logic land, crash, wen
);

  logic [15:0] alt_plus_vel;

  bcdaddsub4 altplus(.a(alt), .b(vel), .op(1'b0), .s(alt_plus_vel));
  logic wen_tmp, crash_tmp, land_tmp, temp;
  always_comb begin
    // Default values
    land = 1'b0;
    crash = 1'b0;
    wen = 1'b0;

    if (~(land | crash)) begin
      if (alt_plus_vel == 16'h0000 || alt_plus_vel[15] == 1) begin
        if (vel < 16'h9970) begin
          crash = 1'b1;
          land = 1'b0;
        end else begin
          crash = 1'b0;
          land = 1'b1;
        end
      end  else begin
        wen = 1'b1;
      end
    end

    if (temp == 1) begin 
        crash = 1'b0;
        land = 1'b0;
        wen = 1'b0;
      end
  end

  always_ff @(posedge clk or posedge rst) begin
    if (rst) begin
      temp <= 1;
    end
  end

endmodule

