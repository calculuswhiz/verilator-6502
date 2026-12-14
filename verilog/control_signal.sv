module control_signal
	import cpu_pkg::*;
	import control_pkg::*;
	import cpu_state_pkg::*;
	import opcode_info_pkg::*;
(
	input clk,

	input p_flags_t P_in,
	input opcode_t IR_in,
	input alu_flags_t ALU_flags_in,
	input ALUA_sign,
	input [7:0] mem_data,

	input cpu_state_t state,
	input rdy,

	// See cpu_interrupts.sv
	input take_interrupt,
	input in_interrupt,
	input use_nmi_vector,

	output logic [7:0] ctl_IRvect,
	output p_flags_t ctl_Pvect,

	// The ALU's inputs and carry depend on its flags.
	/* verilator lint_off UNOPTFLAT */
	output ctl_t ctl,
	/* verilator lint_on UNOPTFLAT */

	output logic stall,
	output page_invalid_state_t page_invalid_state,
	output logic [7:0] next_state_path
);

	// For states below $100, the fields of the opcode they're named after
	opcode_t state_opcode;
	assign state_opcode = opcode_of(state);

	// What the current state asks for. The states only set these, and the work
	// is done once, after `case (state)`. Verilator copies whatever a state
	// calls into every branch that reaches it, so calling the bigger helpers
	// from the states makes the generated C++ several times larger.
	data_bus_source_t data_bus_source;
	membus_h_source_t membus_h_source;
	membus_l_source_t membus_l_source;
	// Clear the page state, or fix the page if the mode is indexed
	logic fix_page;
	logic run_group1;
	opcode_t group1_opcode;
	logic run_group2;
	// The operand is in DL, not TL
	logic group2_in_DL;
	logic unhandled_state;

	localparam BRK_OPCODE = 8'h00;

	let data_bus_enables = {ctl.X_en, ctl.Y_en, ctl.Sd_en, ctl.ALUd_en, ctl.A_en,
		ctl.PCLd_en, ctl.PCHd_en, ctl.DLd_en, ctl.DHd_en, ctl.TLd_en, ctl.THd_en,
		ctl.Pd_en, ctl.IR_en, ctl.memd_en};
	let membus_h_enables = {ctl.Spagem_en, ctl.PCHm_en, ctl.DHm_en, ctl.THm_en,
		ctl.IRQH_en};
	let membus_l_enables = {ctl.Sm_en, ctl.ALUm_en, ctl.PCLm_en, ctl.DLm_en,
		ctl.TLm_en, ctl.IRQL_en};

	function void set_write_mem();
		ctl.mem_rw = 0;
		ctl.memd_en = 0;
	endfunction

	function void set_read_mem();
		ctl.mem_rw = 1;
		ctl.memd_en = 1;
	endfunction

	function void mask_alu_p(alu_flags_t mask);
		if (mask.N) ctl_Pvect.N = ALU_flags_in.N;
		if (mask.V) ctl_Pvect.V = ALU_flags_in.V;
		if (mask.Z) ctl_Pvect.Z = ALU_flags_in.Z;
		if (mask.C) ctl_Pvect.C = ALU_flags_in.C;
		ctl.P_ld = 1;
	endfunction

	function void fix_page_addressor();
		unique case (page_invalid_state)
			page_normal: ;
			page_inc:
				ctl.DH_inc = 1;
			page_dec:
				ctl.DH_dec = 1;
		endcase
	endfunction

	// For an opcode's own read state: abs,X and abs,Y fix the page their
	// index crossed, if any. Every other mode clears the page state, so it
	// doesn't carry into later instructions.
	function void fix_page_if_indexed();
		case (opcode_info(opcode_of(state)).mode)
			mode_abx, mode_aby: fix_page_addressor();
			default: page_invalid_state = page_normal;
		endcase
	endfunction

	function void check_page_invalid_state(bit is_signed);
		if (is_signed) begin
			if (~ALUA_sign & ALU_flags_in.C)
				page_invalid_state = page_inc;
			else if (ALUA_sign & ~ALU_flags_in.C)
				page_invalid_state = page_dec;
			else
				page_invalid_state = page_normal;
		end
		else begin
			if (ALU_flags_in.C)
				page_invalid_state = page_inc;
			else
				page_invalid_state = page_normal;
		end
	endfunction

	function void fetch_address_opcode();
		set_read_mem();
		set_mem_bus_source(PCHm, PCLm);
		ctl.PCL_inc = 1;
	endfunction

	// An interrupt throws the opcode away and runs BRK in its place, leaving
	// PC on the instruction to return to.
	function void fetch_opcode();
		set_read_mem();
		set_mem_bus_source(PCHm, PCLm);
		ctl.IR_ld = 1;
		if (take_interrupt) begin
			next_state_path = BRK_OPCODE;
			ctl.IRmux_sel = ir_sel_ctl_IRvect;
		end
		else
			ctl.PCL_inc = 1;
	endfunction

	function void do_alu(aluop_t op, alu_mux_src_a_t a_src, alu_mux_src_b_t b_src);
		ctl.ALU_op = op;
		ctl.ALU_Amux_sel = a_src;
		ctl.ALU_Bmux_sel = b_src;
	endfunction

	function void set_data_bus_source(data_bus_source_t source);
		data_bus_source = source;
	endfunction

	function void set_mem_bus_source(
		membus_h_source_t source_h,
		membus_l_source_t source_l);
		membus_h_source = source_h;
		membus_l_source = source_l;
	endfunction

	function void do_a_op(aluop_t op, alu_flags_t flags);
		do_alu(op, alu_sel_a_A, alu_sel_b_data_bus);
		ctl.A_ld = 1;
		ctl.Amux_sel = a_sel_ALU_out;
		mask_alu_p(flags);
	endfunction

	function void do_compare(alu_mux_src_a_t src);
		do_alu(alu_adc, src, alu_sel_b_data_bus);
		ctl.b_invert = 1;
		// Since we're subtracting.
		ctl.C_ctl = 1;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 1});
	endfunction

	typedef struct packed { logic A, X, Y; } axy_t;

	function void do_load(axy_t dest);
		ctl.A_ld = dest.A;
		ctl.X_ld = dest.X;
		ctl.Y_ld = dest.Y;
		ctl.ALU_Amux_sel = alu_sel_a_data_bus;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
	endfunction

	// The operand is on the data bus
	function void do_group1(opcode_t opcode);
		case (group1_op_t'(opcode.op))
			g1_ora: do_a_op(alu_ora, '{N: 1, V: 0, Z: 1, C: 0});
			g1_and: do_a_op(alu_and, '{N: 1, V: 0, Z: 1, C: 0});
			g1_eor: do_a_op(alu_eor, '{N: 1, V: 0, Z: 1, C: 0});
			g1_adc: begin
				do_a_op(alu_adc, '{N: 1, V: 1, Z: 1, C: 1});
				ctl.C_ctl = P_in.C;
			end
			g1_lda: do_load('{A: 1, X: 0, Y: 0});
			g1_cmp: do_compare(alu_sel_a_A);
			g1_sbc: begin
				do_a_op(alu_adc, '{N: 1, V: 1, Z: 1, C: 1});
				ctl.C_ctl = P_in.C;
				ctl.b_invert = 1;
			end
			default: $error("Not a group-1 read op %x", opcode);
		endcase
	endfunction

	function void do_asl_acc();
		do_alu(alu_adc, alu_sel_a_A, alu_sel_b_A);
		ctl.Amux_sel = a_sel_ALU_out;
		ctl.A_ld = 1;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 1});
	endfunction

	function void do_lsr_acc();
		do_alu(alu_ror, alu_sel_a_A, alu_sel_b_A);
		ctl.Amux_sel = a_sel_ALU_out;
		ctl.A_ld = 1;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 1});
	endfunction

	// A = A AND M, then C = N
	function void do_anc();
		do_a_op(alu_and, '{N: 1, V: 0, Z: 1, C: 0});
		ctl_Pvect.C = ALU_flags_in.N;
	endfunction

	// A = (A AND M) >> 1
	function void do_alr();
		do_alu(alu_alr, alu_sel_a_A, alu_sel_b_data_bus);
		ctl.A_ld = 1;
		ctl.Amux_sel = a_sel_ALU_out;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 1});
	endfunction

	// A = (A AND M) ROR 1, then C = bit 6 and V = bit 6 XOR bit 5 (done in the ALU)
	function void do_arr();
		do_alu(alu_arr, alu_sel_a_A, alu_sel_b_data_bus);
		ctl.C_ctl = P_in.C;
		ctl.A_ld = 1;
		ctl.Amux_sel = a_sel_ALU_out;
		mask_alu_p('{N: 1, V: 1, Z: 1, C: 1});
	endfunction

	// X = (A AND X) - M, without borrow in. Flags as CMP
	function void do_axs();
		do_alu(alu_adc, alu_sel_a_AX, alu_sel_b_data_bus);
		ctl.b_invert = 1;
		ctl.C_ctl = 1;
		ctl.X_ld = 1;
		ctl.Xmux_sel = x_sel_ALU_out;
		mask_alu_p('{N: 1, V: 0, Z: 1, C: 1});
	endfunction

	/*
		Read-modify-write ops pick their operation with IR[7:5].
		1. Modify, in the opcode's own state. The group-2 op (ASL ROL LSR ROR
		   DEC INC) runs on the operand in TL (zpg, zpx, abs, abx, aby,
		   addressed by D) or DL ((zp,X) and (zp),Y, addressed by T). Shifts set
		   C from the bit shifted out. Like the NMOS 6502, this cycle writes the
		   unchanged operand back to memory.
		2. Unofficial ops (SLO RLA SRE RRA DCP ISC, xxx_xx11) then combine,
		   during the write state. The new value is on the data bus, and A gets
		   the group-1 op of A and that value, with that op's flags. RRA's ADC
		   sees the carry from step 1.
		The official ops set N and Z in step 1; the unofficial ones leave them
		to step 2.
	*/
	function automatic bit is_uo_rmw();
		return IR_in.group == group_uo;
	endfunction

	function void do_group2_modify(bit operand_in_DL);
		let opnd_a = operand_in_DL ? alu_sel_a_DL : alu_sel_a_TL;
		let opnd_b = operand_in_DL ? alu_sel_b_DL : alu_sel_b_TL;
		let set_nz = ~is_uo_rmw();
		let op = group2_op_t'(IR_in.op);
		let is_shift = op inside {g2_asl, g2_rol, g2_lsr, g2_ror};
		case (op)
			// ASL: M + M
			g2_asl: do_alu(alu_adc, opnd_a, opnd_b);
			// ROL: M + M + C
			g2_rol: begin
				do_alu(alu_adc, opnd_a, opnd_b);
				ctl.C_ctl = P_in.C;
			end
			g2_lsr: do_alu(alu_ror, opnd_a, opnd_b);
			g2_ror: begin
				do_alu(alu_ror, opnd_a, opnd_b);
				ctl.C_ctl = P_in.C;
			end
			// DEC: M + ~1 + 1
			g2_dec: begin
				do_alu(alu_adc, opnd_a, alu_sel_b_1);
				ctl.b_invert = 1;
				ctl.C_ctl = 1;
			end
			g2_inc: do_alu(alu_adc, opnd_a, alu_sel_b_1);
			default:
				$error("Not a read-modify-write op %x", IR_in);
		endcase
		// Shifts set C; unofficial DEC and INC set nothing
		if (set_nz | is_shift)
			mask_alu_p('{N: set_nz, V: 0, Z: set_nz, C: is_shift});
		if (operand_in_DL) begin
			ctl.DLmux_sel = dl_sel_ALU_out;
			ctl.DL_ld = 1;
		end
		else begin
			ctl.TLmux_sel = tl_sel_ALU_out;
			ctl.TL_ld = 1;
		end
	endfunction

	function void do_uo_rmw_combine();
		if (group1_op_t'(IR_in.op) inside {g1_sta, g1_lda})
			$error("Not an unofficial read-modify-write op %x", IR_in);
		else begin
			run_group1 = 1;
			group1_opcode = IR_in;
		end
	endfunction

	// M = A AND X
	function void do_sax();
		do_alu(alu_pas, alu_sel_a_AX, alu_sel_b_A);
		set_data_bus_source(db_src_ALUd);
	endfunction

	// page_invalid_state as of the end of the last cycle. States that don't
	// compute a new one carry this forward, so it lasts until the next
	// indexing state overwrites it. Power-on value, before any reset:
	/* verilator lint_off PROCASSINIT */
	page_invalid_state_t page_held = page_normal;
	/* verilator lint_on PROCASSINIT */

	always_ff @(posedge clk) begin
		if (~stall)
			page_held <= page_invalid_state;
	end

	always_comb begin
		ctl_Pvect = P_in;
		ctl_IRvect = BRK_OPCODE;

		// Every control signal is off, every mux selects its 0 input (the
		// data bus for the register muxes, A for the ALU's) and the ALU passes
		// a through. Resets are active low, and memory reads unless a state
		// writes: without that, a state that touches no memory would keep the
		// last state's read/write.
		ctl = '0;
		ctl.DH_rst_n = 1;
		ctl.PC_reset_n = 1;
		ctl.ALU_op = alu_pas;
		ctl.mem_rw = 1;
		ctl.P_B = 1;

		// Some stack instructions need to use IR_in.
		next_state_path = mem_data;

		page_invalid_state = page_held;

		data_bus_source = none_d;
		membus_h_source = none_h;
		membus_l_source = none_l;
		fix_page = 0;
		run_group1 = 0;
		group1_opcode = state_opcode;
		run_group2 = 0;
		group2_in_DL = 0;
		unhandled_state = 0;

		case (state)
			FETCH: fetch_opcode();
			// Boot loads PC from the reset vector. As on the 6502, reset sets I
			// and takes 3 off S, like an interrupt that pushes nothing.
			BOOT_1: begin
				ctl_Pvect.I = 1;
				ctl.P_ld = 1;
				ctl.S_dec = 1;
				ctl.PCL_inc = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.DL_ld = 1;
			end
			BOOT_2: begin
				ctl.S_dec = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.PCL_ld = 1;
				ctl.PCLmux_sel = pcl_sel_DL_out;
				ctl.PCH_ld = 1;
			end
			ABSOLUTE_1, BRANCH: begin
				ctl.PCL_inc = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.DL_ld = 1;
			end
			ABSOLUTE_2: begin
				ctl.PCL_inc = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.DH_ld = 1;
			end
			ABSOLUTE_R: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.TL_ld = 1;
			end
			ABSOLUTE_X: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.DH_ld = 1;
				do_alu(alu_adc, alu_sel_a_X, alu_sel_b_DL);
				ctl.DLmux_sel = dl_sel_ALU_out;
				ctl.DL_ld = 1;
				ctl.PCL_inc = 1;
				check_page_invalid_state(.is_signed(0));
			end
			ABSOLUTE_Y: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.DH_ld = 1;
				do_alu(alu_adc, alu_sel_a_Y, alu_sel_b_DL);
				ctl.DLmux_sel = dl_sel_ALU_out;
				ctl.DL_ld = 1;
				ctl.PCL_inc = 1;
				check_page_invalid_state(.is_signed(0));
			end
			ABSOLUTE_XYR: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.TL_ld = 1;
				fix_page_addressor();
			end
			ABSOLUTE_XYR_PAGE: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.TL_ld = 1;
			end
			ABSOLUTE_W, ZEROPAGE_W: begin
				set_write_mem();
				set_mem_bus_source(DHm, DLm);
				set_data_bus_source(db_src_TLd);
				if (is_uo_rmw())
					do_uo_rmw_combine();
			end
			BRANCH_CHECK: begin
				if (is_branch_taken(IR_in, P_in)) begin
					ctl.IR_ld = 1;
					set_read_mem();
					set_mem_bus_source(PCHm, ALUm);
					do_alu(alu_adc, alu_sel_a_DL, alu_sel_b_PCL);
					ctl.PCLmux_sel = pcl_sel_memory_bus_l;
					ctl.PCL_ld = 1;
					check_page_invalid_state(.is_signed(1));
				end else
					fetch_opcode();
			end
			BRANCH_TAKEN: begin
				ctl.IR_ld = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				unique case (page_invalid_state)
					page_normal:
						fetch_opcode();
					page_inc:
						ctl.PCH_inc = 1;
					page_dec:
						ctl.PCH_dec = 1;
				endcase
			end
			// BRK skips the byte after it. An interrupt returns to PC as it is.
			BRK_IMP_1: begin
				fetch_address_opcode();
				ctl.PCL_inc = ~in_interrupt;
				ctl.IR_ld = 1;
			end
			BRK_IMP_2: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.S_dec = 1;
				set_data_bus_source(db_src_PCHd);
			end
			BRK_IMP_3: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.S_dec = 1;
				set_data_bus_source(db_src_PCLd);
			end
			BRK_IMP_4: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.S_dec = 1;
				set_data_bus_source(db_src_Pd);
				ctl.P_B = ~in_interrupt;
				ctl_Pvect.I = 1;
				ctl.P_ld = 1;
			end
			BRK_IMP_5: begin
				set_read_mem();
				set_mem_bus_source(IRQH, IRQL);
				ctl.IRQLmux_sel = use_nmi_vector ? irql_sel_fa : irql_sel_fe;
				ctl.PCL_ld = 1;
			end
			IDY_2: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.DL_inc = 1;
				ctl.TL_ld = 1;
			end
			IDY_3: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_alu(alu_adc, alu_sel_a_Y, alu_sel_b_TL);
				ctl.TH_ld = 1;
				check_page_invalid_state(.is_signed(0));
				ctl.TLmux_sel = tl_sel_ALU_out;
				ctl.TL_ld = 1;
			end
			// Dummy read from the unfixed address
			IDY_PAGE: begin
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				if (page_invalid_state != page_normal)
					ctl.TH_inc = 1;
			end
			IDY_R, XID_R: begin
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				ctl.DL_ld = 1;
			end
			IDY_W, XID_W: begin
				set_write_mem();
				set_mem_bus_source(THm, TLm);
				set_data_bus_source(db_src_DLd);
				do_uo_rmw_combine();
			end
			BOOT_3: begin
				ctl.S_dec = 1;
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
			end
			BUS_NOP: begin
				// No operand, so PC is already in the right place.
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
			end
			INDIRECT_1: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.DL_inc = 1;
				ctl.TL_ld = 1;
			end
			JSR_ABS_1: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.PCL_inc = 1;
				ctl.DL_ld = 1;
			end
			JSR_ABS_2: begin
				/* See Instruction Timings. "internal operation"
					Seems to do nothing 
				*/
			end
			JSR_ABS_3: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				set_data_bus_source(db_src_PCHd);
				ctl.S_dec = 1;
			end
			JSR_ABS_4: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				set_data_bus_source(db_src_PCLd);
				ctl.S_dec = 1;
			end
			PLA_IMP_1, PLP_IMP_1,
			RTI_IMP_1, RTS_IMP_1:
				ctl.S_inc = 1;
			RTI_IMP_2: begin
				set_read_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.Pmux_sel = p_sel_data_bus;
				ctl.P_ld = 1;
				ctl.S_inc = 1;
			end
			RTI_IMP_3, RTS_IMP_2: begin
				ctl.S_inc = 1;
				set_read_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.PCL_ld = 1;
			end
			RTS_IMP_3, RTI_IMP: begin
				set_read_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.PCH_ld = 1;
			end
			XID_1, IDY_1: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.PCL_inc = 1;
				ctl.DL_ld = 1;
				ctl.DH_rst_n = 0;
			end
			XID_2: begin
				do_alu(alu_adc, alu_sel_a_DL, alu_sel_b_X);
				set_data_bus_source(db_src_ALUd);
				ctl.DL_ld = 1;
			end
			XID_3: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.DL_inc = 1;
				ctl.TL_ld = 1;
			end
			XID_4: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.TH_ld = 1;
			end
			ZEROPAGE: begin
				fetch_address_opcode();
				ctl.DHmux_sel = dh_sel_zero;
				ctl.DH_ld = 1;
				ctl.DL_ld = 1;
				ctl.DH_rst_n = 0;
			end
			ZEROPAGE_R: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.TL_ld = 1;
			end
			ZEROPAGE_X: begin
				set_data_bus_source(db_src_DLd);
				do_alu(alu_adc, alu_sel_a_data_bus, alu_sel_b_X);
				set_mem_bus_source(none_h, ALUm);
				ctl.DLmux_sel = dl_sel_memory_bus_l;
				ctl.DL_ld = 1;
			end
			ZEROPAGE_Y: begin
				set_data_bus_source(db_src_DLd);
				do_alu(alu_adc, alu_sel_a_data_bus, alu_sel_b_Y);
				set_mem_bus_source(none_h, ALUm);
				ctl.DLmux_sel = dl_sel_memory_bus_l;
				ctl.DL_ld = 1;
			end
			// #region Stack
			BRK_IMP: begin
				set_read_mem();
				set_mem_bus_source(IRQH, IRQL);
				ctl.IRQLmux_sel = use_nmi_vector ? irql_sel_fb : irql_sel_ff;
				ctl.PCH_ld = 1;
			end
			RTS_IMP:
				ctl.PCL_inc = 1;
			PHA_IMP: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				set_data_bus_source(db_src_A);
				ctl.S_dec = 1;
				next_state_path = IR_in;
			end
			PHP_IMP: begin
				set_write_mem();
				set_mem_bus_source(Spagem, Sm);
				set_data_bus_source(db_src_Pd);
				ctl.S_dec = 1;
				next_state_path = IR_in;
			end
			PLA_IMP: begin
				set_read_mem();
				set_mem_bus_source(Spagem, Sm);
				do_load('{A: 1, X: 0, Y: 0});
				next_state_path = IR_in;
			end
			PLP_IMP: begin
				set_read_mem();
				set_mem_bus_source(Spagem, Sm);
				ctl.Pmux_sel = p_sel_data_bus;
				ctl.P_ld = 1;
				next_state_path = IR_in;
			end
			JSR_ABS: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.PCLmux_sel = pcl_sel_DL_out;
				ctl.PCL_ld = 1;
				ctl.PCH_ld = 1;
			end
			// #endregion Stack
			// #region IMM
			ORA_IMM, AND_IMM, EOR_IMM, ADC_IMM,
			LDA_IMM, CMP_IMM, SBC_IMM, SBC_IMM_U: begin
				fetch_address_opcode();
				run_group1 = 1;
			end
			CPX_IMM: begin
				fetch_address_opcode();
				do_compare(alu_sel_a_X);
			end
			CPY_IMM: begin
				fetch_address_opcode();
				do_compare(alu_sel_a_Y);
			end
			LDX_IMM: begin
				fetch_address_opcode();
				do_load('{A: 0, X: 1, Y: 0});
			end
			LDY_IMM: begin
				fetch_address_opcode();
				do_load('{A: 0, X: 0, Y: 1});
			end
			// UO
			ANC_IMMa, ANC_IMMb: begin
				fetch_address_opcode();
				do_anc();
			end
			ALR_IMM: begin
				fetch_address_opcode();
				do_alr();
			end
			ARR_IMM: begin
				fetch_address_opcode();
				do_arr();
			end
			LAX_IMM: begin
				fetch_address_opcode();
				do_load('{A: 1, X: 1, Y: 0});
			end
			AXS_IMM: begin
				fetch_address_opcode();
				do_axs();
			end
			// #endregion IMM
			// #region IMP/ACC
			ASL_ACC: begin
				do_asl_acc();
			end
			CLC_IMP, CLD_IMP, CLI_IMP, CLV_IMP,
			SEC_IMP, SED_IMP, SEI_IMP: begin
				case (state)
					CLC_IMP: ctl_Pvect.C = 0;
					SEC_IMP: ctl_Pvect.C = 1;
					CLD_IMP: ctl_Pvect.D = 0;
					SED_IMP: ctl_Pvect.D = 1;
					CLI_IMP: ctl_Pvect.I = 0;
					SEI_IMP: ctl_Pvect.I = 1;
					CLV_IMP: ctl_Pvect.V = 0;
					default: ;
				endcase
				ctl.P_ld = 1;
			end
			DEX_IMP, DEY_IMP: begin
				let to_x = state == DEX_IMP;
				do_alu(alu_adc, to_x ? alu_sel_a_X : alu_sel_a_Y, alu_sel_b_1);
				ctl.b_invert = 1;
				ctl.C_ctl = 1'b1;
				set_data_bus_source(db_src_ALUd);
				ctl.X_ld = to_x;
				ctl.Y_ld = ~to_x;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			INX_IMP, INY_IMP: begin
				let to_x = state == INX_IMP;
				do_alu(alu_adc, to_x ? alu_sel_a_X : alu_sel_a_Y, alu_sel_b_1);
				set_data_bus_source(db_src_ALUd);
				ctl.X_ld = to_x;
				ctl.Y_ld = ~to_x;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			LSR_ACC: begin
				do_lsr_acc();
			end
			NOP_IMP,
			// UO
			NOP_IMPa, NOP_IMPb, NOP_IMPc, NOP_IMPd, NOP_IMPe, NOP_IMPf: begin
			end
			// UO. Skip the operand
			NOP_IMMa, NOP_IMMb, NOP_IMMc, NOP_IMMd, NOP_IMMe:
				fetch_address_opcode();
			ROL_ACC: begin
				do_asl_acc();
				ctl.C_ctl = P_in.C;
			end
			ROR_ACC: begin
				do_lsr_acc();
				ctl.C_ctl = P_in.C;
			end
			TAX_IMP: begin
				set_data_bus_source(db_src_A);
				ctl.X_ld = 1;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			TAY_IMP: begin
				set_data_bus_source(db_src_A);
				ctl.Y_ld = 1;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			TSX_IMP: begin
				set_data_bus_source(db_src_Sd);
				do_load('{A: 0, X: 1, Y: 0});
			end
			TXA_IMP: begin
				ctl.ALU_Amux_sel = alu_sel_a_X;
				set_data_bus_source(db_src_X);
				ctl.A_ld = 1;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			TYA_IMP: begin
				ctl.ALU_Amux_sel = alu_sel_a_Y;
				set_data_bus_source(db_src_Y);
				ctl.A_ld = 1;
				mask_alu_p('{N: 1, V: 0, Z: 1, C: 0});
			end
			TXS_IMP: begin
				set_data_bus_source(db_src_X);
				ctl.S_ld = 1;
			end
			// #endregion IMP/ACC
			// #region ZPG, ABS-R, AB[XY]
			ORA_ZPG, ORA_ZPX, ORA_ABS, ORA_ABX, ORA_ABY,
			AND_ZPG, AND_ZPX, AND_ABS, AND_ABX, AND_ABY,
			EOR_ZPG, EOR_ZPX, EOR_ABS, EOR_ABX, EOR_ABY,
			ADC_ZPG, ADC_ZPX, ADC_ABS, ADC_ABX, ADC_ABY,
			LDA_ZPG, LDA_ZPX, LDA_ABS, LDA_ABX, LDA_ABY,
			CMP_ZPG, CMP_ZPX, CMP_ABS, CMP_ABX, CMP_ABY,
			SBC_ZPG, SBC_ZPX, SBC_ABS, SBC_ABX, SBC_ABY: begin
				fix_page = 1;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				run_group1 = 1;
			end
			BIT_ZPG, BIT_ABS: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_alu(alu_and, alu_sel_a_A, alu_sel_b_data_bus);
				ctl.Amux_sel = a_sel_ALU_out;
				ctl_Pvect.N = mem_data[7];
				ctl_Pvect.V = mem_data[6];
				mask_alu_p('{N: 0, V: 0, Z: 1, C: 0});
			end
			CPX_ZPG, CPX_ABS, CPY_ZPG, CPY_ABS: begin
				page_invalid_state = page_normal;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_compare(state inside {CPX_ZPG, CPX_ABS} ? alu_sel_a_X : alu_sel_a_Y);
			end
			// UO. Read the operand like LDA would, but keep nothing
			NOP_ABXa, NOP_ABXb, NOP_ABXc, NOP_ABXd, NOP_ABXe, NOP_ABXf,
			NOP_ZPGa, NOP_ZPGb, NOP_ZPGc,
			NOP_ZPXa, NOP_ZPXb, NOP_ZPXc, NOP_ZPXd, NOP_ZPXe, NOP_ZPXf,
			NOP_ABS: begin
				fix_page = 1;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
			end
			LDX_ABY,
			LDX_ZPG, LDX_ZPY, LDX_ABS: begin
				fix_page = 1;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_load('{A: 0, X: 1, Y:0});
			end
			LDY_ABX,
			LDY_ZPG, LDY_ZPX, LDY_ABS: begin
				fix_page = 1;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_load('{A: 0, X: 0, Y:1});
			end
			ASL_ZPG, ASL_ZPX, ASL_ABS, ASL_ABX,
			ROL_ZPG, ROL_ZPX, ROL_ABS, ROL_ABX,
			LSR_ZPG, LSR_ZPX, LSR_ABS, LSR_ABX,
			ROR_ZPG, ROR_ZPX, ROR_ABS, ROR_ABX,
			DEC_ZPG, DEC_ZPX, DEC_ABS, DEC_ABX,
			INC_ZPG, INC_ZPX, INC_ABS, INC_ABX,
			// UO
			SLO_ZPG, SLO_ZPX, SLO_ABS, SLO_ABX, SLO_ABY,
			RLA_ZPG, RLA_ZPX, RLA_ABS, RLA_ABX, RLA_ABY,
			SRE_ZPG, SRE_ZPX, SRE_ABS, SRE_ABX, SRE_ABY,
			RRA_ZPG, RRA_ZPX, RRA_ABS, RRA_ABX, RRA_ABY,
			DCP_ZPG, DCP_ZPX, DCP_ABS, DCP_ABX, DCP_ABY,
			ISC_ZPG, ISC_ZPX, ISC_ABS, ISC_ABX, ISC_ABY: begin
				// Write the unchanged value back while modifying, like the
				// NMOS 6502
				set_write_mem();
				set_mem_bus_source(DHm, DLm);
				set_data_bus_source(db_src_TLd);
				run_group2 = 1;
			end
			// UO
			LAX_ABY,
			LAX_ZPG, LAX_ZPY, LAX_ABS: begin
				fix_page = 1;
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				do_load('{A: 1, X: 1, Y: 0});
			end
			// #endregion
			// #region ABS/ZPG-W
			STA_ZPG, STA_ZPX, STA_ABS, STA_ABX, STA_ABY,
			STX_ZPG, STX_ZPY, STX_ABS,
			STY_ZPG, STY_ZPX, STY_ABS: begin
				set_write_mem();
				set_mem_bus_source(DHm, DLm);
				case (state_opcode.group)
					group_1: set_data_bus_source(db_src_A);
					group_2: set_data_bus_source(db_src_X);
					group_0: set_data_bus_source(db_src_Y);
					default: ;
				endcase
			end
			// UO
			SAX_ZPG, SAX_ZPY, SAX_ABS: begin
				set_write_mem();
				set_mem_bus_source(DHm, DLm);
				do_sax();
			end
			// #endregion
			// #region UO read-modify-write, modify step
			SLO_XID, RLA_XID, SRE_XID, RRA_XID, DCP_XID, ISC_XID,
			SLO_IDY, RLA_IDY, SRE_IDY, RRA_IDY, DCP_IDY, ISC_IDY: begin
				set_write_mem();
				set_mem_bus_source(THm, TLm);
				set_data_bus_source(db_src_DLd);
				run_group2 = 1;
				group2_in_DL = 1;
			end
			// #endregion
			// #region XID
			// `page_invalid_state = page_normal` ensures that page crosses are reset by fetch time
			ORA_XID, AND_XID, EOR_XID, ADC_XID,
			LDA_XID, CMP_XID, SBC_XID: begin
				page_invalid_state = page_normal;
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				run_group1 = 1;
			end
			STA_XID: begin
				page_invalid_state = page_normal;
				set_write_mem();
				set_mem_bus_source(THm, TLm);
				set_data_bus_source(db_src_A);
			end
			// UO
			LAX_XID: begin
				page_invalid_state = page_normal;
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				do_load('{A: 1, X: 1, Y: 0});
			end
			SAX_XID: begin
				page_invalid_state = page_normal;
				set_write_mem();
				set_mem_bus_source(THm, TLm);
				do_sax();
			end
			// #endregion XID
			// #region IDY
			// This reads from the unfixed address. If the page crossed, the
			// fixup state reads again once TH is fixed.
			ORA_IDY, AND_IDY, EOR_IDY, ADC_IDY,
			LDA_IDY, CMP_IDY, SBC_IDY: begin
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				if (page_invalid_state != page_normal)
					ctl.TH_inc = 1;
				else
					run_group1 = 1;
			end
			// The write is always in the fixup state
			STA_IDY: begin
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				if (page_invalid_state != page_normal)
					ctl.TH_inc = 1;
			end
			// UO
			LAX_IDY: begin
				set_read_mem();
				set_mem_bus_source(THm, TLm);
				if (page_invalid_state != page_normal)
					ctl.TH_inc = 1;
				else
					do_load('{A: 1, X: 1, Y: 0});
			end
			// #endregion
			// #region JMP
			JMP_ABS: begin
				set_read_mem();
				set_mem_bus_source(PCHm, PCLm);
				ctl.PCH_ld = 1;
				ctl.PCLmux_sel = pcl_sel_DL_out;
				ctl.PCL_ld = 1;
			end
			JMP_IND: begin
				set_read_mem();
				set_mem_bus_source(DHm, DLm);
				ctl.PCH_ld = 1;
				ctl.PCLmux_sel = pcl_sel_TL_out;
				ctl.PCL_ld = 1;
			end
			// #endregion JMP
			// Reads $ffff forever, as the 6502 does
			JAMMED: begin
				set_read_mem();
				set_mem_bus_source(IRQH, IRQL);
				ctl.IRQLmux_sel = irql_sel_ff;
			end
			default: unhandled_state = 1;
		endcase

		if (unhandled_state) $warning("Not implemented. %s", state);
		if (fix_page) fix_page_if_indexed();
		// DH_inc means the index crossed a page, so this read is from the wrong
		// address. Skip the op: the fixup state reads again and runs it.
		if (run_group1 & ~ctl.DH_inc) do_group1(group1_opcode);
		if (run_group2) do_group2_modify(group2_in_DL);

		unique case (data_bus_source)
			none_d: ;
			db_src_X: ctl.X_en = 1;
			db_src_Y: ctl.Y_en = 1;
			db_src_Sd: ctl.Sd_en = 1;
			db_src_ALUd: ctl.ALUd_en = 1;
			db_src_A: ctl.A_en = 1;
			db_src_PCLd: ctl.PCLd_en = 1;
			db_src_PCHd: ctl.PCHd_en = 1;
			db_src_DLd: ctl.DLd_en = 1;
			db_src_DHd: ctl.DHd_en = 1;
			db_src_TLd: ctl.TLd_en = 1;
			db_src_THd: ctl.THd_en = 1;
			db_src_Pd: ctl.Pd_en = 1;
			db_src_memd: ctl.memd_en = 1;
		endcase

		unique case (membus_h_source)
			none_h: ;
			Spagem: ctl.Spagem_en = 1;
			PCHm: ctl.PCHm_en = 1;
			DHm: ctl.DHm_en = 1;
			THm: ctl.THm_en = 1;
			IRQH: ctl.IRQH_en = 1;
		endcase

		unique case (membus_l_source)
			none_l: ;
			Sm: ctl.Sm_en = 1;
			ALUm: ctl.ALUm_en = 1;
			PCLm: ctl.PCLm_en = 1;
			DLm: ctl.DLm_en = 1;
			TLm: ctl.TLm_en = 1;
			IRQL: ctl.IRQL_en = 1;
		endcase

		// RDY only holds up reads. A stalled cycle keeps driving the buses, but
		// changes no register, so it can run again.
		stall = ~rdy & ctl.mem_rw;
		if (stall) begin
			{ctl.X_ld, ctl.Y_ld, ctl.A_ld, ctl.P_ld, ctl.IR_ld} = '0;
			{ctl.S_ld, ctl.S_inc, ctl.S_dec} = '0;
			{ctl.PCL_ld, ctl.PCH_ld, ctl.PCL_inc, ctl.PCH_inc, ctl.PCH_dec} = '0;
			{ctl.DL_ld, ctl.DH_ld, ctl.DL_inc, ctl.DH_inc, ctl.DH_dec} = '0;
			{ctl.TL_ld, ctl.TH_ld, ctl.TH_inc} = '0;
			ctl.DH_rst_n = 1;
		end

		// The buses OR their drivers together, so at most one may be enabled.
		data_enable_check: assert ($onehot0(data_bus_enables))
		else $error("Conflicting data bus enables %b, %s", data_bus_enables, state);

		membus_h_enable: assert ($onehot0(membus_h_enables))
		else $error("Conflicting mem bus (high) enables %b, %s", membus_h_enables, state);

		membus_l_enable: assert ($onehot0(membus_l_enables))
		else $error("Conflicting mem bus (low) enables %b, %s", membus_l_enables, state);
	end

endmodule
