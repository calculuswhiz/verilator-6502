// Select values for the datapath's muxes and bus drivers, set by control.
// Import with `import control_pkg::*;`.
package control_pkg;

	typedef enum logic [2:0] {
		aluSel_a_A = 0,
		aluSel_a_X = 1,
		aluSel_a_Y = 2,
		aluSel_a_DL = 3,
		aluSel_a_data_bus = 4,
		// UO, e.g. AXS
		aluSel_a_AX = 5,
		// Currently unused
		aluSel_a_1 = 6,
		aluSel_a_TL = 7
	} alu_mux_src_a_t;

	typedef enum logic [2:0] {
		aluSel_b_A = 0,
		aluSel_b_X = 1,
		aluSel_b_Y = 2,
		aluSel_b_DL = 3,
		aluSel_b_data_bus = 4,
		aluSel_b_PCL = 5,
		aluSel_b_1 = 6,
		aluSel_b_TL = 7
	} alu_mux_src_b_t;

	typedef enum logic [1:0] {
		pclSel_data_bus = 0,
		pclSel_memory_bus_l = 1,
		pclSel_DL_out = 2,
		pclSel_TL_out = 3
	} pcl_mux_src_t;

	typedef enum logic [1:0] {
		dlSel_data_bus = 0,
		dlSel_memory_bus_l = 1,
		dlSel_ALU_out = 2
	} dl_mux_src_t;

	typedef enum logic [1:0] {
		tlSel_data_bus = 0,
		tlSel_memory_bus_l = 1,
		tlSel_ALU_out = 2
	} tl_mux_src_t;

	typedef enum logic { 
		sSel_data_bus = 0, 
		sSel_memory_bus_l = 1 
	} s_mux_src_t;

	typedef enum logic { 
		aSel_data_bus = 0, 
		aSel_ALU_out = 1 
	} a_mux_src_t;

	typedef enum logic { 
		xSel_data_bus = 0, 
		xSel_ALU_out = 1 
	} x_mux_src_t;

	typedef enum logic { 
		pchSel_data_bus = 0, 
		pchSel_memory_bus_h = 1 
	} pch_mux_src_t;

	typedef enum logic { 
		dhSel_data_bus = 0, 
		dhSel_zero = 1 
	} dh_mux_src_t;

	typedef enum logic { 
		pSel_ctl_pvect = 0, 
		pSel_data_bus = 1 
	} p_mux_src_t;

	typedef enum logic { 
		irSel_data_bus = 0, 
		irSel_ctl_irvect = 1 
	} ir_mux_src_t;

	typedef enum logic { 
		irqlSel_fe = 0, 
		irqlSel_ff = 1 
	} irql_mux_src_t;

	typedef enum {
		db_src_X,
		db_src_Y,
		db_src_Sd,
		db_src_ALUd,
		db_src_A,
		db_src_PCLd,
		db_src_PCHd,
		db_src_DLd,
		db_src_DHd,
		db_src_TLd,
		db_src_THd,
		db_src_Pd,
		db_src_memd
	} data_bus_source_t;

	// memd source is already covered by the read/write function

	typedef enum {
		NONE_h, Spagem, PCHm, DHm, THm, IRQH
	} membus_h_source_t;
	typedef enum {
		NONE_l, Sm, ALUm, PCLm, DLm, TLm, IRQL
	} membus_l_source_t;

	// Every control signal control_signal sets, as one value. Each field is
	// active high unless named _n. With --trace-structs, the VCD shows each
	// field under the struct.
	typedef struct packed {
		// Reset (active low)
		logic DH_rst_n, PC_reset_n;

		// Drive a bus: d is the data bus, m the memory bus
		logic X_en, Y_en, Sd_en, Sm_en, Spagem_en, A_en;
		logic PCLd_en, PCLm_en, PCHd_en, PCHm_en;
		logic DLd_en, DLm_en, DHd_en, DHm_en;
		logic TLd_en, TLm_en, THd_en, THm_en;
		logic Pd_en, IR_en;
		logic ALUd_en, ALUm_en;
		logic memd_en;
		logic IRQH_en, IRQL_en;

		// Load, increment or decrement a register
		logic X_ld, Y_ld, S_ld, S_inc, S_dec, A_ld;
		logic PCL_ld, PCH_ld;
		logic PCL_inc, PCH_inc, PCH_dec;
		logic DL_ld, DH_ld;
		logic DL_inc, DH_inc, DH_dec;
		logic TL_ld, TH_ld;
		logic TH_inc;
		logic P_ld, IR_ld;

		// Mux selects
		s_mux_src_t Smux_sel;
		a_mux_src_t Amux_sel;
		x_mux_src_t Xmux_sel;
		alu_mux_src_a_t ALU_Amux_sel;
		alu_mux_src_b_t ALU_Bmux_sel;
		pcl_mux_src_t PCLmux_sel;
		pch_mux_src_t PCHmux_sel;
		dl_mux_src_t DLmux_sel;
		dh_mux_src_t DHmux_sel;
		tl_mux_src_t TLmux_sel;
		p_mux_src_t Pmux_sel;
		ir_mux_src_t IRmux_sel;
		irql_mux_src_t IRQLmux_sel;

		// ALU
		cpu_pkg::aluop_t aluop;
		logic b_invert;
		// The ALU's carry in
		logic C_ctl;

		// Memory: 1 reads, 0 writes
		logic mem_rW;
	} ctl_t;

endpackage
