// Watches the NMI and IRQ lines and decides when the CPU answers them.
//
// A taken interrupt replaces the opcode being fetched with BRK, whose states
// then push PC and P and load the vector. This follows the NMOS 6502's timing
// (https://www.nesdev.org/wiki/CPU_interrupts):
// - The lines are sampled at the end of every cycle, and the CPU acts on what
//   they were at the end of an instruction's second-to-last cycle. CLI, SEI
//   and PLP change I after that, so they take effect one instruction late.
// - A stalled cycle doesn't end, so only the last try of it counts. The lines
//   are still sampled meanwhile.
// - A taken branch doesn't look again in its extra cycle, unless it crosses a
//   page.
// - BRK and interrupts don't look at all, so a handler's first instruction
//   always runs.
// - An NMI that arrives early enough in a BRK or IRQ takes over its vector.
module cpu_interrupts
	import cpu_state_pkg::*;
(
	input clk,
	input force_reset_n,

	// NMI is taken once per falling edge, IRQ for as long as it is low
	input nmi_n,
	input irq_n,
	// The I flag
	input irq_disable,

	input cpu_state_t state,
	// The state is about to run again
	input stall,
	// The state is fetching an opcode
	input sync,

	// Replace the opcode being fetched with BRK. Only meaningful during sync.
	output logic take_interrupt,
	// The BRK states are running for an interrupt, not a BRK
	output logic in_interrupt,
	// Those states should load NMI's vector, not IRQ's
	output logic use_nmi_vector
);

	// The lines at the end of the last cycle. NMI's starts low so that a line
	// that is low at power-on doesn't count as an edge.
	logic nmi_n_held, irq_held;
	// An NMI edge that hasn't been answered yet
	logic nmi_pending;

	wire detected = nmi_pending | (irq_held & ~irq_disable);

	always_ff @(posedge clk) begin
		nmi_n_held <= nmi_n;
		irq_held <= ~irq_n;

		if (~force_reset_n) begin
			nmi_pending <= 0;
			take_interrupt <= 0;
			in_interrupt <= 0;
			use_nmi_vector <= 0;
		end
		else begin
			// The vector is settled just before it's read. (This is a write
			// cycle, so it never stalls.)
			if (state == BRK_IMP_4) begin
				use_nmi_vector <= nmi_pending;
				nmi_pending <= 0;
			end
			// After the above, so that a new edge isn't lost
			if (nmi_n_held & ~nmi_n)
				nmi_pending <= 1;

			if (sync & ~stall)
				in_interrupt <= take_interrupt;

			// This runs at the end of the state, and the next fetch uses the
			// result. `detected` is the lines one cycle earlier.
			if (~stall) case (state)
				BRK_IMP: take_interrupt <= 0;
				// Branch taken: keep what BRANCH saw
				BRANCH_CHECK: if (sync) take_interrupt <= detected;
				// Not a fetch if the branch crossed a page
				BRANCH_TAKEN: take_interrupt <= detected | (take_interrupt & ~sync);
				default: take_interrupt <= detected;
			endcase
		end
	end

endmodule
