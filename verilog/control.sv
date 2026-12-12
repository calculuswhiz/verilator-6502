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
	output p_flags_t ctl_pvect,

	/* verilator lint_off UNOPTFLAT */
	output ctl_t ctl,
	/* verilator lint_on UNOPTFLAT */

	output cpu_state_t state_out,
	output logic sync_out
);
	cpu_state_t state;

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
