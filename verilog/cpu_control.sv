module cpu_control
	import cpu_pkg::*;
	import control_pkg::*;
	import cpu_state_pkg::*;
(
	input force_reset_n,

	input clk,

	input nmi_n,
	input irq_n,
	input rdy,

	input p_flags_t P_in,
	input [7:0] IR_in,
	input alu_flags_t ALU_flags_in,
	input ALUA_sign,
	input [7:0] mem_data,

	output logic [7:0] ctl_IRvect,
	output p_flags_t ctl_Pvect,

	/* verilator lint_off UNOPTFLAT */
	output ctl_t ctl,
	/* verilator lint_on UNOPTFLAT */

	output cpu_state_t state_out,
	output logic sync_out,
	// This opcode fetch is thrown away to answer an interrupt
	output logic interrupt_out
);
	cpu_state_t state;

	page_invalid_state_t page_invalid_state;

	// Source select. IR_out or mem_data.
	logic [7:0] next_state_path;

	// This cycle will be repeated, so nothing may change at its end
	logic stall;

	logic take_interrupt, in_interrupt, use_nmi_vector;

	cpu_interrupts Interrupts(
		.*,
		.irq_disable(P_in.I),
		.sync(sync_out)
	);

	control_signal CtlSignal(.*);

	control_state CtlState(
		.*,
		.sync(sync_out)
	);

	assign state_out = state;
	assign interrupt_out = sync_out & take_interrupt;

endmodule
