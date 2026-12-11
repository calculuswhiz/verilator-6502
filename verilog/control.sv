// This is what issues the control signals necessary for the processor to run.
// Also, determines next state
module control
	import cpu_pkg::*;
	import control_pkg::*;
	import cpu_state_pkg::*;
(
	input forceReset_n,

	input clk,

	input [7:0] P_in,
	input [7:0] IR_in,
	input alu_flags_t alu_flags_in,
	// Tells us if positive or negative
	input ALUA_sign,
	input [7:0] mem_data,

	output logic [7:0] ctl_irvect,
	output PFlags ctl_pvect,

	// Control signals:
	// Reset (neg. edge):
	output logic DH_rst_n,
	output logic PC_reset_n,
	// Enable:
	output logic X_en, Y_en, Sd_en, Sm_en, Spagem_en, A_en,
	output logic PCLd_en, PCLm_en, PCHd_en, PCHm_en,
	output logic DLd_en, DLm_en, DHd_en, DHm_en,
	output logic TLd_en, TLm_en, THd_en, THm_en,
	output logic Pd_en, IR_en,
	output logic ALUd_en, ALUm_en,
	output logic memd_en,
	output logic IRQH_en, IRQL_en,

	// Load:
	output logic X_ld, Y_ld, S_ld, S_inc, S_dec, A_ld,
	output logic PCL_ld, PCH_ld,
	output logic PCL_inc, PCH_inc, PCH_dec,
	output logic DL_ld, DH_ld,
	output logic DL_inc, DH_inc, DH_dec,
	output logic TL_ld, TH_ld,
	output logic TH_inc,
	output logic P_ld, IR_ld,

	// Selection:
	output s_mux_src Smux_sel,
	output a_mux_src Amux_sel,
	output x_mux_src Xmux_sel,
	// output SID_sel,
	output alu_mux_src_a ALU_Amux_sel,
	output alu_mux_src_b ALU_Bmux_sel,
	output pcl_mux_src PCLmux_sel,
	output pch_mux_src PCHmux_sel,
	output dl_mux_src DLmux_sel,
	output dh_mux_src DHmux_sel,
	output tl_mux_src TLmux_sel,
	output p_mux_src Pmux_sel,
	output ir_mux_src IRmux_sel,
	output irql_mux_src IRQLmux_sel,

	// Other ALU signals:
	/* verilator lint_off UNOPTFLAT */
	output aluop_t aluop,
	output logic b_invert,
	/* verilator lint_on UNOPTFLAT */
	// Selectively decide whether to send these flags to the ALU
	output logic C_ctl,

	output logic mem_rW,

	output cpu_state state_out,
	output logic sync_out
);
	cpu_state state;

	page_invalid_state_t page_invalid_state;

	// Source select. IR_out or mem_data.
	logic [7:0] next_state_path;

	// .* connects every port to the signal of the same name in this module
	control_signal CtlSignal(.*);

	control_state CtlState(
		.*,
		.sync(sync_out)
	);

	assign state_out = state;

endmodule
