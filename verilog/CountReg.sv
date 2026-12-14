// This is used for the D and T registers. (Not PC as reset logic differs)
// It is useful because it is 16 bits and can correct invalidation 
// (i.e. page crossings), if necessary.
module CountReg
	import cpu_pkg::*;
(
	input clk,

	input load_h,
	input load_l,

	// l_inc increments L only, wrapping within the page like the NMOS 6502
	// (2A03) does for zero page pointers and JMP ($xxff).
	input l_inc,
	input h_inc,
	input h_dec,

	input word_t reg_in,

	input h_rst_n,

	output word_t reg_out
);

	word_t data;

	always_ff @(posedge clk) begin
		priority if (~h_rst_n) begin 
			data.h <= 8'h00;
			data.l <= load_l ? reg_in.l : data.l;
		end else if (l_inc) begin
			data.h <= data.h;
			data.l <= data.l + 1'b1;
		end
		else if (h_inc) begin
			data.h <= data.h + 1'b1;
			data.l <= data.l;
		end else if (h_dec) begin 
			data.h <= data.h - 1'b1;
			data.l <= data.l;
		end else begin
			data.h <= load_h ? reg_in.h : data.h;
			data.l <= load_l ? reg_in.l : data.l;
		end
	end

	assign reg_out = data;

endmodule
