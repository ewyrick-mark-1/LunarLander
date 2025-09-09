//MODULES FROM OTHER LABS

module ssdec (
    input logic [3:0] in,
    input logic enable,
    output logic [6:0] out
);
    assign out = (in == 4'b0000 & enable) ? 7'b0111111 : 
    (in == 4'b0001 & enable) ? 7'b0000110 :
    (in == 4'b0010 & enable) ? 7'b1011011 :
    (in == 4'b0011 & enable) ? 7'b1001111 :
    (in == 4'b0100 & enable) ? 7'b1100110 :
    (in == 4'b0101 & enable) ? 7'b1101101 :
    (in == 4'b0110 & enable) ? 7'b1111101 :
    (in == 4'b0111 & enable) ? 7'b0000111 :
    (in == 4'b1000 & enable) ? 7'b1111111 :
    (in == 4'b1001 & enable) ? 7'b1100111 :
    (in == 4'b1010 & enable) ? 7'b1110111 :
    (in == 4'b1011 & enable) ? 7'b1111100 :
    (in == 4'b1100 & enable) ? 7'b0111001 :
    (in == 4'b1101 & enable) ? 7'b1011110 :
    (in == 4'b1110 & enable) ? 7'b1111001 :
    (in == 4'b1111 & enable) ? 7'b1110001 : 7'b0000000; 

endmodule



module keysync (
    input  logic       clk,     
    input  logic       rst,      
    input  logic [19:0] keyin,   
    output logic [4:0] keyout,   // Encoded output
    output logic       keyclk  
);

    logic [1:0] sync; 

    
    always_comb begin
        keyout[0] = keyin[1]  | 
                    keyin[3]  | 
                    keyin[5]  | 
                    keyin[7]  | 
                    keyin[9]  |
                    keyin[11] | 
                    keyin[13] | 
                    keyin[15] | 
                    keyin[17] | 
                    keyin[19];
        keyout[1] = keyin[2]  | 
                    keyin[3]  | 
                    keyin[6]  | 
                    keyin[7]  | 
                    keyin[10] |
                    keyin[11] | 
                    keyin[14] | 
                    keyin[15] | 
                    keyin[18] | 
                    keyin[19];
        keyout[2] = keyin[4]  | 
                    keyin[5]  | 
                    keyin[6]  | 
                    keyin[7]  | 
                    keyin[12] |
                    keyin[13] | 
                    keyin[14] | 
                    keyin[15];
        keyout[3] = keyin[8]  | 
                    keyin[9]  | 
                    keyin[10] | 
                    keyin[11] | 
                    keyin[12] |
                    keyin[13] | 
                    keyin[14] | 
                    keyin[15];
        keyout[4] = |keyin[19:16];
    end

    
    always_ff @(posedge clk or posedge rst) begin
        if (rst) begin
        
            sync <= 2'b00;
            
            
        end else begin
            sync[0] <= |keyin; 
            
            sync[1] <= sync[0];
        end
    end

    assign keyclk = sync[1]; 

endmodule

module clock_psc (
    input  logic       clk,
    input  logic       rst,
    input  logic [7:0] lim,

    output logic       hzX
);

  integer ctr = 0;
  logic temp;

  always @(posedge clk, posedge rst) begin
      if (rst) begin
        temp = 1'b0;
        ctr = 0;
      end else if(clk) begin
        ctr = ctr + 1;
        if (ctr[7:0] > lim) begin
          ctr = 0;
          temp = ~temp;
        end 
      end
    end 
assign hzX = lim == 8'b0 ? clk : temp;

endmodule
