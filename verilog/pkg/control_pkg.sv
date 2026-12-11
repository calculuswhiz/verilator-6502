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
	} alu_mux_src_a;

	typedef enum logic [2:0] {
		aluSel_b_A = 0,
		aluSel_b_X = 1,
		aluSel_b_Y = 2,
		aluSel_b_DL = 3,
		aluSel_b_data_bus = 4,
		aluSel_b_PCL = 5,
		aluSel_b_1 = 6,
		aluSel_b_TL = 7
	} alu_mux_src_b;

	typedef enum logic [1:0] {
		pclSel_data_bus = 0,
		pclSel_memory_bus_l = 1,
		pclSel_DL_out = 2,
		pclSel_TL_out = 3
	} pcl_mux_src;

	typedef enum logic [1:0] {
		dlSel_data_bus = 0,
		dlSel_memory_bus_l = 1,
		dlSel_ALU_out = 2
	} dl_mux_src;

	typedef enum logic [1:0] {
		tlSel_data_bus = 0,
		tlSel_memory_bus_l = 1,
		tlSel_ALU_out = 2
	} tl_mux_src;

	typedef enum logic { 
		sSel_data_bus = 0, 
		sSel_memory_bus_l = 1 
	} s_mux_src;

	typedef enum logic { 
		aSel_data_bus = 0, 
		aSel_ALU_out = 1 
	} a_mux_src;

	typedef enum logic { 
		xSel_data_bus = 0, 
		xSel_ALU_out = 1 
	} x_mux_src;

	typedef enum logic { 
		pchSel_data_bus = 0, 
		pchSel_memory_bus_h = 1 
	} pch_mux_src;

	typedef enum logic { 
		dhSel_data_bus = 0, 
		dhSel_zero = 1 
	} dh_mux_src;

	typedef enum logic { 
		pSel_ctl_pvect = 0, 
		pSel_data_bus = 1 
	} p_mux_src;

	typedef enum logic { 
		irSel_data_bus = 0, 
		irSel_ctl_irvect = 1 
	} ir_mux_src;

	typedef enum logic { 
		irqlSel_fe = 0, 
		irqlSel_ff = 1 
	} irql_mux_src;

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

endpackage
