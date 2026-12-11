// Simple ALU. Doesn't do a whole lot. Doesn't really have to.
module ALU
	import cpu_pkg::*;
(
	input [7:0] a,
	input [7:0] b,
	// Lets us share logic with add and consolidate a lot of logic
	input b_invert,
	input carryIn,

	input aluop_t operation,

	// Arithmetic flags:
	output logic negative,
	output logic overflow,
	output logic zero,
	output logic carry,

	output logic [7:0] f
);

	// The operations are listed with aluop_t in cpu_pkg. The control unit
	// picks which to use:
	// - alu_adc also subtracts (with b_invert), and does INC, DEC, ASL and ROL.
	// - alu_ror also does LSR.
	// - alu_alr and alu_arr take the accumulator as a and the memory value as
	//   b, and shift a AND b.
	// The unofficial read-modify-write ops (SLO, RLA, ...) need nothing
	// special: control runs the shift and the group-1 op in separate cycles.
	// - alu_pas, and any unused code, passes a through.

	wire [8:0] b_prime = {1'b0, (b_invert ? ~b : b)};
	// Part of the control -> ALU -> flags -> control loop, like result below
	/* verilator lint_off UNOPTFLAT */
	logic [8:0] b_2_prime;
	/* verilator lint_on UNOPTFLAT */

	always_comb begin
		case (operation)
			alu_alr, alu_arr:
				b_2_prime = 9'(a) & b_prime;
			default:
				b_2_prime = b_prime;
		endcase
	end

	logic [8:0] result;

	// Part of the control -> ALU -> flags -> control loop (see topLevel's alu_flags)
	/* verilator lint_off UNOPTFLAT */
	always_comb begin
		case (operation)
			alu_adc:
				result = 9'(a) + b_2_prime + 9'(carryIn);
			alu_eor:
				result = 9'(a) ^ b_2_prime;
			alu_ora:
				result = 9'(a) | b_2_prime;
			alu_and:
				result = 9'(a) & b_2_prime;
			alu_ror, alu_alr, alu_arr:
				result = {b_2_prime[0], carryIn, b_2_prime[7:1]};
			default:
				result = 9'(a);
		endcase
	/* verilator lint_on UNOPTFLAT */

		// From NESDEV +: (result ^ A) & (result ^ memory) & $80
		// From NESDEV -: (result ^ A) & (result ^ ~memory) & $80
		overflow = (result[7] ^ a[7]) & (result[7] ^ b_2_prime[7]);
		carry = result[8];
		// ARR's C and V come from bits 6 and 5 of the rotated result
		if (operation == alu_arr) begin
			carry = result[6];
			overflow = result[6] ^ result[5];
		end
		negative = result[7];
		zero = result[7:0] == 0;
		f = result[7:0];
	end


endmodule
