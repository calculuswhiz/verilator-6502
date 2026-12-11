`include "./svh/PFlags.svh"
`include "./svh/page_invalid_state_t.svh"
`include "./svh/opCodeInfo.svh"

module control_state (
	input forceReset_n,
  input clk,
  input [7:0] IR_in,
  /* verilator lint_off UNUSEDSIGNAL */
	// Not all bits used by CPU in 6502
	PFlags P_in,
  /* verilator lint_on UNUSEDSIGNAL */
  input page_invalid_state_t page_invalid_state,

  input logic [7:0] next_state_path,
  input [7:0] mem_data,

  output cpu_state state,
  // High during opcode-fetch cycles (like the 6502's SYNC pin). Debug only.
  output logic sync
);

  cpu_state next_state;

  // Uses IR's branch opcode bits against P. Only meaningful in branch states.
  wire branch_taken =
    (IR_in[7] & ~IR_in[6] & ~(IR_in[5] ^ P_in.C))
    | (IR_in[7] & IR_in[6] & ~(IR_in[5] ^ P_in.Z))
    | (~IR_in[7] & IR_in[6] & ~(IR_in[5] ^ P_in.V))
    | (~IR_in[7] & ~IR_in[6] & ~(IR_in[5] ^ P_in.N));

  // Opcode is fetched in these cases (mirrors the decode branch below).
  assign sync = state == fetch
    | (state == BRANCH_CHECK & ~branch_taken)
    | (state == BRANCH_TAKEN & page_invalid_state == page_normal);

  // Addressing mode and access of: the opcode being fetched, the one in IR,
  // and the one whose last cycle(s) this state is (states below $100 are
  // named after their opcode).
  /* verilator lint_off UNUSEDSIGNAL */
  // Only an opcode's own state needs its fixup
  opcode_info_t fetched, ir;
  /* verilator lint_on UNUSEDSIGNAL */
  opcode_info_t current;
  assign fetched = opcode_info(next_state_path);
  assign ir = opcode_info(IR_in);
  assign current = opcode_info(state[7:0]);

  // Leaves an addressing state for the opcode itself, or for the extra read
  // cycle a read-modify-write needs first.
  function automatic cpu_state to_opcode_unless_rmw(cpu_state rmw_state);
    return ir.access == access_rmw ? rmw_state : (cpu_state)'({4'h0, IR_in});
  endfunction

  function automatic cpu_state unexpected(string where);
    $display("Unrecognized IR code %s %x", where, IR_in);
    return ERROR;
  endfunction

  // Where an opcode goes after its own state: usually the next fetch
  function automatic cpu_state after_opcode();
    case (current.mode)
      mode_none: begin
        $display("State Error Encountered. %d", state.name());
        return ERROR;
      end
      // A page cross redoes the read at the fixed address. (zp),Y stores
      // always take that extra cycle, and read-modify-writes write back.
      mode_abx, mode_aby, mode_idy:
        case (current.access)
          access_read:
            return page_invalid_state != page_normal ? (cpu_state)'({4'h0, current.fixup}) : fetch;
          access_write:
            return current.mode == mode_idy ? (cpu_state)'({4'h0, current.fixup}) : fetch;
          access_rmw:
            return current.mode == mode_idy ? IDY_W : ABSOLUTE_W;
          default:
            return fetch;
        endcase
      mode_abs:
        return current.access == access_rmw ? ABSOLUTE_W : fetch;
      mode_zpg, mode_zpx, mode_zpy:
        return current.access == access_rmw ? ZEROPAGE_W : fetch;
      mode_xid:
        return current.access == access_rmw ? XID_W : fetch;
      mode_rel:
        return BRANCH;
      default:
        return fetch;
    endcase
  endfunction

  // The first state of a freshly fetched opcode
  function automatic cpu_state decode();
    let opcode = (cpu_state)'({4'h0, next_state_path});
    case (opcode)
      JSR_ABS: return JSR_ABS_1;
      BRK_IMP: return BRK_IMP_1;
      // One cycle that reads the next byte and throws it away
      RTI_IMP, RTS_IMP, PHA_IMP, PHP_IMP, PLA_IMP, PLP_IMP: return BUS_NOP;
      default:
        case (fetched.mode)
          mode_imp, mode_imm: return opcode;
          mode_rel: return BRANCH;
          mode_zpg, mode_zpx, mode_zpy: return ZEROPAGE;
          mode_abs, mode_abx, mode_aby, mode_ind: return ABSOLUTE_1;
          mode_xid: return XID_1;
          mode_idy: return IDY_1;
          default: begin
            $error(
              "Invalid no-branch state %x in %s. Mem: %x, IR: %x",
              next_state_path,
              state.name(),
              mem_data,
              IR_in
            );
            return ERROR;
          end
        endcase
    endcase
  endfunction

  always @(negedge clk) begin
		let ir_opcode = (cpu_state)'({4'h0, IR_in});
		if (state[11:8] == 4'h0)
			next_state <= after_opcode();
		else case (state)
			boot_1: next_state <= boot_2;
			boot_2: next_state <= boot_3;
			boot_3, ABSOLUTE_W, ZEROPAGE_W, XID_W, IDY_W:
				next_state <= fetch;

			// Decode. Instruction will be pre-decoded for certain non-fetch states
			fetch, BRANCH_CHECK, BRANCH_TAKEN: begin
				if (state == BRANCH_TAKEN & page_invalid_state != page_normal)
					next_state <= fetch;
				else if (state == BRANCH_CHECK & branch_taken)
					next_state <= BRANCH_TAKEN;
				else
					next_state <= decode();
			end
			BRANCH: next_state <= BRANCH_CHECK;

			BUS_NOP: begin
				// Original hardware required this due to having one bus
				case (ir_opcode)
					PLA_IMP: next_state <= PLA_IMP_1;
					PHA_IMP: next_state <= PHA_IMP;
					PLP_IMP: next_state <= PLP_IMP_1;
					PHP_IMP: next_state <= PHP_IMP;
					RTI_IMP: next_state <= RTI_IMP_1;
					RTS_IMP: next_state <= RTS_IMP_1;
					default:
						$error("Somehow ended up here: IR:%x", ir_opcode);
				endcase
			end

			// Absolute: low byte, high byte, then indexing or the access
			ABSOLUTE_1: begin
				if (ir_opcode == JMP_ABS)
					next_state <= JMP_ABS;
				else case (ir.mode)
					mode_abx: next_state <= ABSOLUTE_X;
					mode_aby: next_state <= ABSOLUTE_Y;
					default: next_state <= ABSOLUTE_2;
				endcase
			end
			ABSOLUTE_2: begin
				// JMP and JSR don't come here
				if (ir.mode == mode_abs & ir.access != access_none)
					next_state <= to_opcode_unless_rmw(ABSOLUTE_R);
				else if (ir.mode == mode_ind)
					next_state <= INDIRECT_1;
				else
					next_state <= unexpected("ABSOLUTE_2");
			end
			ABSOLUTE_R, ZEROPAGE_R:
				next_state <= ir_opcode;
			// Indexed reads try the unfixed address in the opcode's state;
			// stores and read-modify-writes always fix the page first.
			ABSOLUTE_X, ABSOLUTE_Y: begin
				if (ir.mode != (state == ABSOLUTE_X ? mode_abx : mode_aby))
					next_state <= unexpected(state.name());
				else if (ir.access == access_read)
					next_state <= ir_opcode;
				else
					next_state <= ABSOLUTE_XYR;
			end
			ABSOLUTE_XYR: begin
				if ((ir.mode != mode_abx & ir.mode != mode_aby) | ir.access == access_read)
					next_state <= unexpected("ABSOLUTE_XYR");
				else
					next_state <= to_opcode_unless_rmw(ABSOLUTE_XYR_PAGE);
			end
			ABSOLUTE_XYR_PAGE: begin
				if ((ir.mode == mode_abx | ir.mode == mode_aby) & ir.access == access_rmw)
					next_state <= ir_opcode;
				else
					next_state <= unexpected("ABSOLUTE_XYR_PAGE");
			end
			INDIRECT_1: begin
				if (ir_opcode == JMP_IND)
					next_state <= JMP_IND;
				else
					next_state <= unexpected("INDIRECT_1");
			end

			// Zero page: address, then indexing or the access
			ZEROPAGE: begin
				case (ir.mode)
					mode_zpg: next_state <= to_opcode_unless_rmw(ZEROPAGE_R);
					mode_zpx: next_state <= ZEROPAGE_X;
					mode_zpy: next_state <= ZEROPAGE_Y;
					default: next_state <= unexpected("ZEROPAGE");
				endcase
			end
			ZEROPAGE_X, ZEROPAGE_Y: begin
				if (ir.mode == mode_zpx | ir.mode == mode_zpy)
					next_state <= to_opcode_unless_rmw(ZEROPAGE_R);
				else
					next_state <= unexpected("ZEROPAGE_X/Y");
			end

			// (zp,X)
			XID_1: next_state <= XID_2;
			XID_2: next_state <= XID_3;
			XID_3: next_state <= XID_4;
			XID_4: begin
				if (ir.mode == mode_xid)
					next_state <= to_opcode_unless_rmw(XID_R);
				else
					next_state <= unexpected("XID_4");
			end
			XID_R: next_state <= ir_opcode;

			// (zp),Y. Read-modify-writes always spend a cycle fixing the high byte.
			IDY_1: next_state <= IDY_2;
			IDY_2: next_state <= IDY_3;
			IDY_3: begin
				if (ir.mode == mode_idy)
					next_state <= to_opcode_unless_rmw(IDY_PAGE);
				else
					next_state <= unexpected("IDY_3");
			end
			IDY_PAGE: next_state <= IDY_R;
			IDY_R: next_state <= ir_opcode;

			// Stack and interrupt sequences
			BRK_IMP_1: next_state <= BRK_IMP_2;
			BRK_IMP_2: next_state <= BRK_IMP_3;
			BRK_IMP_3: next_state <= BRK_IMP_4;
			BRK_IMP_4: next_state <= BRK_IMP_5;
			BRK_IMP_5: next_state <= BRK_IMP;

			RTI_IMP_1: next_state <= RTI_IMP_2;
			RTI_IMP_2: next_state <= RTI_IMP_3;
			RTI_IMP_3: next_state <= RTI_IMP;

			RTS_IMP_1: next_state <= RTS_IMP_2;
			RTS_IMP_2: next_state <= RTS_IMP_3;
			RTS_IMP_3: next_state <= RTS_IMP;

			JSR_ABS_1: next_state <= JSR_ABS_2;
			JSR_ABS_2: next_state <= JSR_ABS_3;
			JSR_ABS_3: next_state <= JSR_ABS_4;
			JSR_ABS_4: next_state <= JSR_ABS;

			PLA_IMP_1: next_state <= PLA_IMP;
			PLP_IMP_1: next_state <= PLP_IMP;

			ERROR: begin
				$display("Machine is in error state. Halting...");
				$finish;
				next_state <= ERROR;
			end
			default: begin
				$display("State Error Encountered. %d", state.name());
				next_state <= ERROR;
			end
		endcase
	end

	always @(posedge clk) begin
		state <= ~forceReset_n ? boot_1 : next_state;
	end

endmodule
