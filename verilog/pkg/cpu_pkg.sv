// Data types shared by the datapath and control. Import with `import cpu_pkg::*;`.
package cpu_pkg;

	// A 16-bit register or bus, split into its high and low bytes
	typedef struct packed {
		logic [7:0] h;
		logic [7:0] l;
	} word_t;

	// The P register [7:0] is NV1B_DIZC. ONE always reads 1. B always reads 0:
	// it is only set in the copy PHP and BRK push.
	typedef struct packed {
		logic N, V, ONE, B, D, I, Z, C;
	} PFlags;

	// Flags out of the ALU
	typedef struct packed {
		logic V, C, N, Z;
	} alu_flags_t;

	// ALU operations
	typedef enum logic [3:0] {
		// Add carry
		alu_adc = 4'h0,
		// Exclusive or
		alu_eor = 4'h1,
		// Bitwise or
		alu_ora = 4'h2,
		// Bitwise and
		alu_and = 4'h3,
		// Rotate right
		alu_ror = 4'h4,
		// For unofficial ops
		// ASL + ORA
		alu_slo = 4'h5,
		// ROL + AND
		alu_rla = 4'h6,
		// LSR + EOR
		alu_sre = 4'h7,
		// ROR + ADC
		alu_rra = 4'h8,
		// AND + LSR
		alu_alr = 4'h9,
		// AND + ROR, with C = bit 6 and V = bit 6 XOR bit 5 of the result
		alu_arr = 4'ha,
		// Pass input A
		alu_pas = 4'hf
	} aluop_t;

	// Whether the address being indexed crossed a page, and which way
	typedef enum logic [1:0] {
		page_normal = 0,
		page_inc = 1,
		page_dec = 2,
		page_undefined = 3
	} page_invalid_state_t;

endpackage
