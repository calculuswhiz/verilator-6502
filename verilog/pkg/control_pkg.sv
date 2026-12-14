// Select values for the datapath's muxes and bus drivers, set by control.
package control_pkg;

	typedef enum logic [2:0] {
		alu_sel_a_A = 0,
		alu_sel_a_X = 1,
		alu_sel_a_Y = 2,
		alu_sel_a_DL = 3,
		alu_sel_a_data_bus = 4,
		alu_sel_a_AX = 5,
		alu_sel_a_1 = 6,
		alu_sel_a_TL = 7
	} alu_mux_src_a_t;

	typedef enum logic [2:0] {
		alu_sel_b_A = 0,
		alu_sel_b_X = 1,
		alu_sel_b_Y = 2,
		alu_sel_b_DL = 3,
		alu_sel_b_data_bus = 4,
		alu_sel_b_PCL = 5,
		alu_sel_b_1 = 6,
		alu_sel_b_TL = 7
	} alu_mux_src_b_t;

	typedef enum logic [1:0] {
		pcl_sel_data_bus = 0,
		pcl_sel_memory_bus_l = 1,
		pcl_sel_DL_out = 2,
		pcl_sel_TL_out = 3
	} pcl_mux_src_t;

	typedef enum logic [1:0] {
		dl_sel_data_bus = 0,
		dl_sel_memory_bus_l = 1,
		dl_sel_ALU_out = 2
	} dl_mux_src_t;

	typedef enum logic [1:0] {
		tl_sel_data_bus = 0,
		tl_sel_memory_bus_l = 1,
		tl_sel_ALU_out = 2
	} tl_mux_src_t;

	typedef enum logic { 
		s_sel_data_bus = 0, 
		s_sel_memory_bus_l = 1 
	} s_mux_src_t;

	typedef enum logic { 
		a_sel_data_bus = 0, 
		a_sel_ALU_out = 1 
	} a_mux_src_t;

	typedef enum logic { 
		x_sel_data_bus = 0, 
		x_sel_ALU_out = 1 
	} x_mux_src_t;

	typedef enum logic { 
		pch_sel_data_bus = 0, 
		pch_sel_memory_bus_h = 1 
	} pch_mux_src_t;

	typedef enum logic { 
		dh_sel_data_bus = 0, 
		dh_sel_zero = 1 
	} dh_mux_src_t;

	typedef enum logic { 
		p_sel_ctl_Pvect = 0, 
		p_sel_data_bus = 1 
	} p_mux_src_t;

	typedef enum logic { 
		ir_sel_data_bus = 0, 
		ir_sel_ctl_IRvect = 1 
	} ir_mux_src_t;

	typedef enum logic [1:0] {
		irql_sel_fe = 0,
		irql_sel_ff = 1,
		irql_sel_fa = 2,
		irql_sel_fb = 3
	} irql_mux_src_t;

	typedef enum {
		none_d,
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

	typedef enum {
		none_h, Spagem, PCHm, DHm, THm, IRQH
	} membus_h_source_t;
	typedef enum {
		none_l, Sm, ALUm, PCLm, DLm, TLm, IRQL
	} membus_l_source_t;

	// Fields are active high unless named _n.
	typedef struct packed {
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

		logic X_ld, Y_ld, S_ld, S_inc, S_dec, A_ld;
		logic PCL_ld, PCH_ld;
		logic PCL_inc, PCH_inc, PCH_dec;
		logic DL_ld, DH_ld;
		logic DL_inc, DH_inc, DH_dec;
		logic TL_ld, TH_ld;
		logic TH_inc;
		logic P_ld, IR_ld;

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

		cpu_pkg::aluop_t ALU_op;
		logic b_invert;
		// B in the copy of P that gets pushed
		logic P_B;
		// The ALU's carry in
		logic C_ctl;

		// 1 reads, 0 writes
		logic mem_rw;
	} ctl_t;

endpackage
