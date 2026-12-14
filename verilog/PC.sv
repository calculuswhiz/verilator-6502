module PC
	import cpu_pkg::*;
(
	input clk,

	input load_PC_h,
	input load_PC_l,

	input l_inc,
	input h_inc,
	input h_dec,

	input word_t PC_in,    
	input reset_n,

	output word_t PC_out
);

	localparam INITIAL_VALUE = 0;
	localparam RESET_VECTOR = 16'hfffc;

	// Power-on value, before any reset
	/* verilator lint_off PROCASSINIT */
	word_t data = INITIAL_VALUE;
	/* verilator lint_on PROCASSINIT */

	always_ff @(posedge clk) begin
		priority if (~reset_n)
			data <= RESET_VECTOR;
		else if (l_inc)
			data <= data + 1'b1;
		else if (h_inc) begin
			data.h <= data.h + 1'b1;
			data.l <= data.l;
		end else if (h_dec) begin 
			data.h <= data.h - 1'b1;
			data.l <= data.l;
		end else begin
			data <= {
				load_PC_h ? PC_in.h : data.h,
				load_PC_l ? PC_in.l : data.l
			};
		end
	end

	assign PC_out = data;

endmodule
