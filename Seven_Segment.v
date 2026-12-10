module Seven_Segment ( 
    input      [3:0] in, 
    output reg [6:0] out
);

always @(*) begin
    case (in)
        // Segments order: {g, f, e, d, c, b, a} (Active Low: 0 = ON, 1 = OFF)
        4'b0000: out = 7'b1000000; // 0 (g=1, others=0)
        4'b0001: out = 7'b1111001; // 1 (b, c ON)
        4'b0010: out = 7'b0100100; // 2 (a, b, g, e, d ON) -> 7'b0100100
        4'b0011: out = 7'b0110000; // 3 (a, b, g, c, d ON) -> 7'b0110000
        4'b0100: out = 7'b0011001; // 4 (f, g, b, c ON) -> 7'b0011001
        4'b0101: out = 7'b0010010; // 5 (a, f, g, c, d ON) -> 7'b0010010
        4'b0110: out = 7'b0000010; // 6 (a, f, e, d, c, g ON) -> 7'b0000010
        4'b0111: out = 7'b1111000; // 7 (a, b, c ON) -> 7'b1111000
        4'b1000: out = 7'b0000000; // 8 (All ON) -> 7'b0000000
        4'b1001: out = 7'b0010000; // 9 (All except e ON) -> 7'b0010000
        
        // Hex fallbacks (if any raw nibbles leak through)
        4'b1010: out = 7'b0001000; // A
        4'b1011: out = 7'b0000011; // b
        4'b1100: out = 7'b1000110; // C
        4'b1101: out = 7'b0100001; // d
       
        
		  
		  // Custom Game-Over Characters (Active Low)
        4'b1110: out = 7'b0001100; // P  (segments g, f, e, b, a ON)
        4'b1111: out = 7'b0111111; // -  (segment g only ON)
		  
		  
		  
		  
		  
		  
		  
		  
		  
        default: out = 7'b1111111; // Blank
    endcase
end
	endmodule