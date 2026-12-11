/*
	S, Stack pointer
*/

module SPReg (
	input clk,

	input load,
	input inc,
	input dec,
	input [7:0] in,

	output [7:0] out
);

// Power-on value. Reset doesn't change S, as on the 6502.
/* verilator lint_off PROCASSINIT */
logic [7:0] data = 8'h00;
/* verilator lint_on PROCASSINIT */

always_ff @(posedge clk) begin
	if(inc)
		data <= data + 1'b1;
	else if(dec)
		data <= data - 1'b1;
	else if(load)
		data <= in;
end

assign out = data;

endmodule
