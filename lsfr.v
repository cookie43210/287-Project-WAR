`timescale 1ns/1ps
// ECE 287 - Simple Sequential Design
// Exercise 1: the LFSR from the slides (unchanged).
// Paste this into the RIGHT pane (design.sv) on EDA Playground.
// Project Comment: taken from drpeterjamieson.com and modified

module lfsr(	input clk,
		input rst,
		input [7:0]seed,
		input en_seed,
		output reg [7:0]number);

always @(posedge clk or negedge rst)
begin
	if (rst == 1'b0)
	begin
		number <= 8'd1;
	end
	else
	begin
		if (en_seed == 1'b1)
		   number <= seed;
		else
		   number <= {number[6], number[5]^number[4], number[4], number[3], number[2], number[1], number[0], number[7]^number[2]};
	end
end
endmodule

