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
		page_dec = 2
	} page_invalid_state_t;

	// An opcode's low two bits (cc) pick its group
	typedef enum logic [1:0] {
		// Branches, flags, stack, jumps, and STY LDY CPY CPX
		group_0 = 2'b00,
		// ORA AND EOR ADC STA LDA CMP SBC
		group_1 = 2'b01,
		// ASL ROL LSR ROR STX LDX DEC INC
		group_2 = 2'b10,
		// Unofficial: mostly a group-2 op followed by the group-1 op
		group_uo = 2'b11
	} opcode_group_t;

	// The aaabbbcc fields of an opcode
	typedef struct packed {
		// aaa: the operation within the group
		logic [2:0] op;
		// bbb: mostly the addressing mode. opcode_info() decodes it.
		logic [2:0] mode;
		opcode_group_t group;
	} opcode_t;

	// Operations (aaa) of group 1, and of the unofficial ops' second step
	typedef enum logic [2:0] {
		g1_ora, g1_and, g1_eor, g1_adc, g1_sta, g1_lda, g1_cmp, g1_sbc
	} group1_op_t;

	// Operations (aaa) of group 2, and of the unofficial ops' first step
	typedef enum logic [2:0] {
		g2_asl, g2_rol, g2_lsr, g2_ror, g2_stx, g2_ldx, g2_dec, g2_inc
	} group2_op_t;

	// Branches are xxy1_0000: xx picks the flag (N V C Z), and the branch is
	// taken when that flag equals y.
	/* verilator lint_off UNUSEDSIGNAL */
	// Reads only the op field and four of the flags
	function automatic logic is_branch_taken(opcode_t opcode, PFlags p);
	/* verilator lint_on UNUSEDSIGNAL */
		logic flag;
		unique case (opcode.op[2:1])
			2'b00: flag = p.N;
			2'b01: flag = p.V;
			2'b10: flag = p.C;
			2'b11: flag = p.Z;
		endcase
		return flag == opcode.op[0];
	endfunction

endpackage
