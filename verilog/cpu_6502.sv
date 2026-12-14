module cpu_6502
	import cpu_pkg::*;
	import control_pkg::*;
	import cpu_state_pkg::*;
(
	input clk,
	input force_reset_n,

	// Interrupts, active low as on the 6502's pins: tie them to 1 if unused.
	// Sampled on the rising edge of clk, which ends a cycle.
	input nmi_n,
	input irq_n,
	// While low, the CPU repeats a read cycle instead of finishing it. Writes
	// finish anyway, as on the NMOS 6502. Tie it to 1 if unused. Sampled with
	// the interrupts, so the CPU is stalled when ~rdy & mem_rw.
	input rdy,

	input [7:0] mem_rdata,
	output mem_rw,
	/* verilator lint_off UNOPTFLAT */
	output [7:0] mem_wdata,
	/* verilator lint_on UNOPTFLAT */
	// The 16-bit ports are plain vectors, not word_t, so the VCD shows their
	// whole value: --trace-structs would split a word_t into h and l.
	output logic [15:0] mem_address,

	output [7:0] dbg_IR_out,
	output [7:0] dbg_A_out,
	output [7:0] dbg_X_out,
	output [7:0] dbg_Y_out,
	output [7:0] dbg_S_out,
	output p_flags_t dbg_P_out,
	output logic [15:0] dbg_D_out,
	output logic [15:0] dbg_T_out,
	output logic [15:0] dbg_PC_out,
	output cpu_state_t dbg_state_out,
	output dbg_sync,
	// High with dbg_sync when an interrupt replaces the instruction at PC
	output dbg_interrupt,
	// The CPU ran KIL, or an unstable opcode that isn't implemented, and is
	// stuck until reset
	output dbg_jammed
);

	// #region Internal Signals
	// The ALU's inputs and carry depend on its flags.
	/* verilator lint_off UNOPTFLAT */
	ctl_t signals;
	/* verilator lint_on UNOPTFLAT */

	// The control block reads these flags while also choosing the ALU's inputs
	/* verilator lint_off UNOPTFLAT */
	alu_flags_t ALU_flags;
	/* verilator lint_on UNOPTFLAT */

	/* verilator lint_off UNOPTFLAT */
	logic [7:0] data_bus;
	word_t memory_bus;
	/* verilator lint_on UNOPTFLAT */

	logic [7:0] X_out, Y_out, A_out;
	wire [7:0] S_out, ALU_out;
	wire [7:0] Xbuf_out, Ybuf_out, Smbuf_out, Spagebuf_out, Sdbuf_out, Abuf_out;
	wire [7:0] ALUdbuf_out, ALUmbuf_out;
	wire word_t PC_out;
	wire word_t PCmbuf_out;
	wire word_t PCdbuf_out;
	wire word_t D_out;
	wire word_t Dmbuf_out;
	wire word_t Ddbuf_out;
	wire word_t T_out;
	wire word_t Tmbuf_out;
	wire word_t Tdbuf_out;
	wire p_flags_t ctl_Pvect;
	p_flags_t P_out;
	// P as it gets pushed
	p_flags_t P_pushed;
	wire [7:0] Pbuf_out;
	wire [7:0] ctl_IRvect;
	logic [7:0] IR_out;
	wire [7:0] IRbuf_out;
	wire word_t IRQbuf_out;

	assign dbg_IR_out = IR_out;
	assign dbg_A_out = A_out;
	assign dbg_X_out = X_out;
	assign dbg_Y_out = Y_out;
	assign dbg_S_out = S_out;
	assign dbg_P_out = P_out;
	assign dbg_PC_out = PC_out;
	assign dbg_D_out = D_out;
	assign dbg_T_out = T_out;
	assign dbg_jammed = dbg_state_out == JAMMED;

	/* verilator lint_off UNOPTFLAT */
	wire [7:0] Smux_out, Amux_out;
	logic [7:0] ALU_Amux_out, ALU_Bmux_out;
	/* verilator lint_on UNOPTFLAT */
	logic [7:0] PCLmux_out;
	wire [7:0] PCHmux_out;
	logic [7:0] DLmux_out;
	wire [7:0] DHmux_out;
	logic [7:0] TLmux_out;
	p_flags_t Pmux_out;
	wire [7:0] IRmux_out;
	logic [7:0] IRQLmux_out;

	wire [7:0] membuf_out;

	// #endregion Internal Signals

	assign mem_wdata = data_bus;
	assign mem_address = memory_bus;
	assign mem_rw = signals.mem_rw;

	// See the datapath diagram for more info

	assign membuf_out = (signals.mem_rw & signals.memd_en) ? mem_rdata : 8'h00;

	// #region X

	always_ff @(posedge clk) begin
		if (signals.X_ld)
			X_out <= signals.Xmux_sel == x_sel_ALU_out ? ALU_out : data_bus;
	end

	assign Xbuf_out = signals.X_en ? X_out : 8'h00;

	// #endregion

	// #region Y

	always_ff @(posedge clk) begin
		if (signals.Y_ld)
			Y_out <= data_bus;
	end

	assign Ybuf_out = signals.Y_en ? Y_out : 8'h00;

	// #endregion

	// #region S

	assign Smux_out = signals.Smux_sel == s_sel_data_bus ? data_bus : memory_bus.l;

	SPReg S_reg(
		.clk(clk),
		.load(signals.S_ld),
		.inc(signals.S_inc),
		// Boot takes 3 off S once, however long reset is held
		.dec(signals.S_dec & force_reset_n),
		.in(Smux_out),
		.out(S_out)
	);

	assign Sdbuf_out = signals.Sd_en ? S_out : 8'h00;
	assign Smbuf_out = signals.Sm_en ? S_out : 8'h00;

	assign Spagebuf_out = signals.Spagem_en ? 8'h01 : 8'h00;

	// #endregion

	// #region ALU

	always_comb begin
		unique case (signals.ALU_Amux_sel)
			alu_sel_a_A: 
				ALU_Amux_out = A_out;
			alu_sel_a_X: 
				ALU_Amux_out = X_out;
			alu_sel_a_Y: 
				ALU_Amux_out = Y_out;
			alu_sel_a_DL: 
				ALU_Amux_out = D_out.l;
			alu_sel_a_data_bus: 
				ALU_Amux_out = data_bus;
			alu_sel_a_AX: 
				ALU_Amux_out = A_out & X_out;
			alu_sel_a_1: 
				ALU_Amux_out = 8'h1;
			alu_sel_a_TL: 
				ALU_Amux_out = T_out.l;
		endcase
	end

	always_comb begin
		unique case (signals.ALU_Bmux_sel)
			alu_sel_b_A: 
				ALU_Bmux_out = A_out;
			alu_sel_b_X: 
				ALU_Bmux_out = X_out;
			alu_sel_b_Y: 
				ALU_Bmux_out = Y_out;
			alu_sel_b_DL: 
				ALU_Bmux_out = D_out.l;
			alu_sel_b_data_bus: 
				ALU_Bmux_out = data_bus;
			alu_sel_b_PCL: 
				ALU_Bmux_out = PC_out.l;
			alu_sel_b_1: 
				ALU_Bmux_out = 8'h1;
			alu_sel_b_TL: 
				ALU_Bmux_out = T_out.l;
		endcase
	end

	ALU ALU_6502(
		.a(ALU_Amux_out),
		.b(ALU_Bmux_out),
		.b_invert(signals.b_invert),
		.carry_in(signals.C_ctl),
		.operation(signals.ALU_op),
		.flags(ALU_flags),
		.f(ALU_out[7:0])
	);

	assign ALUdbuf_out = signals.ALUd_en ? ALU_out : 8'h00;
	assign ALUmbuf_out = signals.ALUm_en ? ALU_out : 8'h00;

	// #endregion

	// #region A

	assign Amux_out = signals.Amux_sel == a_sel_data_bus ? data_bus : ALU_out;

	always_ff @(posedge clk) begin
		if (signals.A_ld)
			A_out <= Amux_out;
	end

	assign Abuf_out = signals.A_en ? A_out : 8'h00;

	// #endregion

	// #region PC

	always_comb begin
		unique case (signals.PCLmux_sel)
			pcl_sel_data_bus: PCLmux_out = data_bus;
			pcl_sel_memory_bus_l: PCLmux_out = memory_bus.l;
			pcl_sel_DL_out: PCLmux_out = D_out.l;
			pcl_sel_TL_out: PCLmux_out = T_out.l;
		endcase
	end

	assign PCHmux_out = signals.PCHmux_sel == pch_sel_data_bus ? data_bus : memory_bus.h;

	PC PC_reg(
		.clk(clk),
		.load_PC_h(signals.PCH_ld),
		.load_PC_l(signals.PCL_ld),
		.l_inc(signals.PCL_inc),
		.h_inc(signals.PCH_inc),
		.h_dec(signals.PCH_dec),
		.PC_in({PCHmux_out, PCLmux_out}),
		.reset_n(signals.PC_reset_n & force_reset_n),
		.PC_out(PC_out)
	);

	assign PCdbuf_out.l = signals.PCLd_en ? PC_out.l : 8'h00;
	assign PCmbuf_out.l = signals.PCLm_en ? PC_out.l : 8'h00;

	assign PCdbuf_out.h = signals.PCHd_en ? PC_out.h : 8'h00;
	assign PCmbuf_out.h = signals.PCHm_en ? PC_out.h : 8'h00;

	// #endregion

	// #region D (data latch)

	always_comb begin
		case (signals.DLmux_sel)
			dl_sel_data_bus: DLmux_out = data_bus;
			dl_sel_memory_bus_l: DLmux_out = memory_bus.l;
			dl_sel_ALU_out: DLmux_out = ALU_out;
			default: DLmux_out = 0;
		endcase
	end

	assign DHmux_out = signals.DHmux_sel == dh_sel_data_bus ? data_bus : 0;

	CountReg D_reg(
		.clk(clk),
		.load_h(signals.DH_ld),
		.load_l(signals.DL_ld),
		.l_inc(signals.DL_inc),
		.h_inc(signals.DH_inc),
		.h_dec(signals.DH_dec),
		.reg_in({DHmux_out, DLmux_out}),
		.h_rst_n(signals.DH_rst_n),
		.reg_out(D_out)
	);

	assign Ddbuf_out.l = signals.DLd_en ? D_out.l : 8'h00;
	assign Dmbuf_out.l = signals.DLm_en ? D_out.l : 8'h00;

	assign Ddbuf_out.h = signals.DHd_en ? D_out.h : 8'h00;
	assign Dmbuf_out.h = signals.DHm_en ? D_out.h : 8'h00;

	// #endregion

	// #region T (transfers data from memory)

	always_comb begin
		case (signals.TLmux_sel)
			tl_sel_data_bus : TLmux_out = data_bus;
			tl_sel_memory_bus_l : TLmux_out = memory_bus.l;
			tl_sel_ALU_out : TLmux_out = ALU_out;
			default: TLmux_out = 0;
		endcase
	end

	CountReg T_reg(
		.clk(clk),
		.load_h(signals.TH_ld),
		.load_l(signals.TL_ld),
		.l_inc(1'b0),
		.h_inc(signals.TH_inc),
		.h_dec(1'b0),
		// Data bus is relevant for indirect modes
		.reg_in({data_bus, TLmux_out}),
		.h_rst_n(1'b1),
		.reg_out(T_out)
	);

	assign Tdbuf_out.l = signals.TLd_en ? T_out.l : 8'h00;
	assign Tmbuf_out.l = signals.TLm_en ? T_out.l : 8'h00;

	assign Tdbuf_out.h = signals.THd_en ? T_out.h : 8'h00;
	assign Tmbuf_out.h = signals.THm_en ? T_out.h : 8'h00;

	// #endregion

	// #region P

	// Bit 5 always reads 1. B (bit 4) isn't a flag: it exists only in the copy
	// of P that gets pushed, so P never stores it and its bus driver adds it.
	// PHP and BRK push it set, and an IRQ or NMI pushes it clear.
	always_comb begin
		Pmux_out = signals.Pmux_sel == p_sel_ctl_Pvect ? ctl_Pvect : data_bus;
		Pmux_out.ONE = 1;
		Pmux_out.B = 0;
	end

	always_ff @(posedge clk) begin
		if (signals.P_ld)
			P_out <= Pmux_out;
	end

	always_comb begin
		P_pushed = P_out;
		P_pushed.B = signals.P_B;
	end

	assign Pbuf_out = signals.Pd_en ? P_pushed : 8'h00;

	// #endregion

	// #region IR

	assign IRmux_out = signals.IRmux_sel == ir_sel_data_bus ? data_bus : ctl_IRvect;

	always_ff @(posedge clk) begin
		if (signals.IR_ld)
			IR_out <= IRmux_out;
	end

	assign IRbuf_out = signals.IR_en ? IR_out : 8'h00;

	// #endregion

	// #region CTL

	cpu_control CTL(
		.*,
		.ctl(signals),
		.P_in(P_out),
		.IR_in(IR_out),
		.ALU_flags_in(ALU_flags),
		.ALUA_sign(ALU_Amux_out[7]),
		.mem_data(mem_rdata),
		.state_out(dbg_state_out),
		.sync_out(dbg_sync),
		.interrupt_out(dbg_interrupt)
	);

	// #endregion

	// #region Interrupts

	assign IRQbuf_out.h = signals.IRQH_en ? 8'hff : 8'h00;

	always_comb begin
		unique case (signals.IRQLmux_sel)
			irql_sel_fe: IRQLmux_out = 8'hfe;
			irql_sel_ff: IRQLmux_out = 8'hff;
			irql_sel_fa: IRQLmux_out = 8'hfa;
			irql_sel_fb: IRQLmux_out = 8'hfb;
		endcase
	end
	assign IRQbuf_out.l = signals.IRQL_en ? IRQLmux_out : 8'h00;

	// #endregion

	// #region bus unions

	// The buses are AND-OR muxes rather than tristates: each disabled buffer
	// drives 0, so ORing them leaves the enabled one. (Driving 'z here would
	// give X in a 4-state simulator, where 0 | z is x.)
	assign data_bus = Xbuf_out
		| Ybuf_out
		| Sdbuf_out
		| ALUdbuf_out
		| Abuf_out
		| PCdbuf_out.l
		| PCdbuf_out.h
		| Ddbuf_out.l
		| Ddbuf_out.h
		| Tdbuf_out.l
		| Tdbuf_out.h
		| Pbuf_out
		| IRbuf_out
		| membuf_out;
	assign memory_bus.h = Dmbuf_out.h
		| PCmbuf_out.h
		| Tmbuf_out.h
		| Spagebuf_out
		| IRQbuf_out.h;
	assign memory_bus.l = ALUmbuf_out
		| Smbuf_out
		| Dmbuf_out.l
		| PCmbuf_out.l
		| Tmbuf_out.l
		| IRQbuf_out.l;

	// #endregion

endmodule
