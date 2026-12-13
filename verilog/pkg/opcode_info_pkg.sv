/* GENERATED (generateOpcodeConstants.odin) from scripts/6502_opcode_table.csv - DO NOT EDIT */
// Addressing mode and memory access of every opcode. control_state.sv
// derives its transitions from these.
package opcode_info_pkg;

	// How an opcode reaches its operand. Accumulator ops count as implied.
	typedef enum logic [3:0] {
		mode_none, // Jams the CPU: JAM and the unstable ANE/SHA/SHX/SHY/TAS/LAS
		mode_imp, mode_imm, mode_rel,
		mode_zpg, mode_zpx, mode_zpy,
		mode_abs, mode_abx, mode_aby, mode_ind,
		mode_xid, mode_idy
	} addr_mode_t;

	// What an opcode does with the memory its operand points at
	typedef enum logic [1:0] {
		access_none, access_read, access_write, access_rmw
	} access_t;

	typedef struct packed {
		addr_mode_t mode;
		access_t access;
		// abs,X / abs,Y / (zp),Y: the same instruction's abs or (zp,X) opcode,
		// which redoes the access once the high byte is fixed. Otherwise 0.
		logic [7:0] fixup;
	} opcode_info_t;

	function automatic opcode_info_t opcode_info(logic [7:0] opcode);
		case (opcode)
			8'h00: return '{mode_imp, access_none, 8'h00}; // BRK imp
			8'h01: return '{mode_xid, access_read, 8'h00}; // ORA xid
			8'h02: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h03: return '{mode_xid, access_rmw, 8'h00}; // SLO xid
			8'h04: return '{mode_zpg, access_read, 8'h00}; // NOP zpg
			8'h05: return '{mode_zpg, access_read, 8'h00}; // ORA zpg
			8'h06: return '{mode_zpg, access_rmw, 8'h00}; // ASL zpg
			8'h07: return '{mode_zpg, access_rmw, 8'h00}; // SLO zpg
			8'h08: return '{mode_imp, access_none, 8'h00}; // PHP imp
			8'h09: return '{mode_imm, access_none, 8'h00}; // ORA imm
			8'h0a: return '{mode_imp, access_none, 8'h00}; // ASL acc
			8'h0b: return '{mode_imm, access_none, 8'h00}; // ANC imm
			8'h0c: return '{mode_abs, access_read, 8'h00}; // NOP abs
			8'h0d: return '{mode_abs, access_read, 8'h00}; // ORA abs
			8'h0e: return '{mode_abs, access_rmw, 8'h00}; // ASL abs
			8'h0f: return '{mode_abs, access_rmw, 8'h00}; // SLO abs
			8'h10: return '{mode_rel, access_none, 8'h00}; // BPL rel
			8'h11: return '{mode_idy, access_read, 8'h01}; // ORA idy
			8'h12: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h13: return '{mode_idy, access_rmw, 8'h03}; // SLO idy
			8'h14: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'h15: return '{mode_zpx, access_read, 8'h00}; // ORA zpx
			8'h16: return '{mode_zpx, access_rmw, 8'h00}; // ASL zpx
			8'h17: return '{mode_zpx, access_rmw, 8'h00}; // SLO zpx
			8'h18: return '{mode_imp, access_none, 8'h00}; // CLC imp
			8'h19: return '{mode_aby, access_read, 8'h0d}; // ORA aby
			8'h1a: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'h1b: return '{mode_aby, access_rmw, 8'h0f}; // SLO aby
			8'h1c: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'h1d: return '{mode_abx, access_read, 8'h0d}; // ORA abx
			8'h1e: return '{mode_abx, access_rmw, 8'h0e}; // ASL abx
			8'h1f: return '{mode_abx, access_rmw, 8'h0f}; // SLO abx
			8'h20: return '{mode_abs, access_none, 8'h00}; // JSR abs
			8'h21: return '{mode_xid, access_read, 8'h00}; // AND xid
			8'h22: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h23: return '{mode_xid, access_rmw, 8'h00}; // RLA xid
			8'h24: return '{mode_zpg, access_read, 8'h00}; // BIT zpg
			8'h25: return '{mode_zpg, access_read, 8'h00}; // AND zpg
			8'h26: return '{mode_zpg, access_rmw, 8'h00}; // ROL zpg
			8'h27: return '{mode_zpg, access_rmw, 8'h00}; // RLA zpg
			8'h28: return '{mode_imp, access_none, 8'h00}; // PLP imp
			8'h29: return '{mode_imm, access_none, 8'h00}; // AND imm
			8'h2a: return '{mode_imp, access_none, 8'h00}; // ROL acc
			8'h2b: return '{mode_imm, access_none, 8'h00}; // ANC imm
			8'h2c: return '{mode_abs, access_read, 8'h00}; // BIT abs
			8'h2d: return '{mode_abs, access_read, 8'h00}; // AND abs
			8'h2e: return '{mode_abs, access_rmw, 8'h00}; // ROL abs
			8'h2f: return '{mode_abs, access_rmw, 8'h00}; // RLA abs
			8'h30: return '{mode_rel, access_none, 8'h00}; // BMI rel
			8'h31: return '{mode_idy, access_read, 8'h21}; // AND idy
			8'h32: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h33: return '{mode_idy, access_rmw, 8'h23}; // RLA idy
			8'h34: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'h35: return '{mode_zpx, access_read, 8'h00}; // AND zpx
			8'h36: return '{mode_zpx, access_rmw, 8'h00}; // ROL zpx
			8'h37: return '{mode_zpx, access_rmw, 8'h00}; // RLA zpx
			8'h38: return '{mode_imp, access_none, 8'h00}; // SEC imp
			8'h39: return '{mode_aby, access_read, 8'h2d}; // AND aby
			8'h3a: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'h3b: return '{mode_aby, access_rmw, 8'h2f}; // RLA aby
			8'h3c: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'h3d: return '{mode_abx, access_read, 8'h2d}; // AND abx
			8'h3e: return '{mode_abx, access_rmw, 8'h2e}; // ROL abx
			8'h3f: return '{mode_abx, access_rmw, 8'h2f}; // RLA abx
			8'h40: return '{mode_imp, access_none, 8'h00}; // RTI imp
			8'h41: return '{mode_xid, access_read, 8'h00}; // EOR xid
			8'h42: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h43: return '{mode_xid, access_rmw, 8'h00}; // SRE xid
			8'h44: return '{mode_zpg, access_read, 8'h00}; // NOP zpg
			8'h45: return '{mode_zpg, access_read, 8'h00}; // EOR zpg
			8'h46: return '{mode_zpg, access_rmw, 8'h00}; // LSR zpg
			8'h47: return '{mode_zpg, access_rmw, 8'h00}; // SRE zpg
			8'h48: return '{mode_imp, access_none, 8'h00}; // PHA imp
			8'h49: return '{mode_imm, access_none, 8'h00}; // EOR imm
			8'h4a: return '{mode_imp, access_none, 8'h00}; // LSR acc
			8'h4b: return '{mode_imm, access_none, 8'h00}; // ALR imm
			8'h4c: return '{mode_abs, access_none, 8'h00}; // JMP abs
			8'h4d: return '{mode_abs, access_read, 8'h00}; // EOR abs
			8'h4e: return '{mode_abs, access_rmw, 8'h00}; // LSR abs
			8'h4f: return '{mode_abs, access_rmw, 8'h00}; // SRE abs
			8'h50: return '{mode_rel, access_none, 8'h00}; // BVC rel
			8'h51: return '{mode_idy, access_read, 8'h41}; // EOR idy
			8'h52: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h53: return '{mode_idy, access_rmw, 8'h43}; // SRE idy
			8'h54: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'h55: return '{mode_zpx, access_read, 8'h00}; // EOR zpx
			8'h56: return '{mode_zpx, access_rmw, 8'h00}; // LSR zpx
			8'h57: return '{mode_zpx, access_rmw, 8'h00}; // SRE zpx
			8'h58: return '{mode_imp, access_none, 8'h00}; // CLI imp
			8'h59: return '{mode_aby, access_read, 8'h4d}; // EOR aby
			8'h5a: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'h5b: return '{mode_aby, access_rmw, 8'h4f}; // SRE aby
			8'h5c: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'h5d: return '{mode_abx, access_read, 8'h4d}; // EOR abx
			8'h5e: return '{mode_abx, access_rmw, 8'h4e}; // LSR abx
			8'h5f: return '{mode_abx, access_rmw, 8'h4f}; // SRE abx
			8'h60: return '{mode_imp, access_none, 8'h00}; // RTS imp
			8'h61: return '{mode_xid, access_read, 8'h00}; // ADC xid
			8'h62: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h63: return '{mode_xid, access_rmw, 8'h00}; // RRA xid
			8'h64: return '{mode_zpg, access_read, 8'h00}; // NOP zpg
			8'h65: return '{mode_zpg, access_read, 8'h00}; // ADC zpg
			8'h66: return '{mode_zpg, access_rmw, 8'h00}; // ROR zpg
			8'h67: return '{mode_zpg, access_rmw, 8'h00}; // RRA zpg
			8'h68: return '{mode_imp, access_none, 8'h00}; // PLA imp
			8'h69: return '{mode_imm, access_none, 8'h00}; // ADC imm
			8'h6a: return '{mode_imp, access_none, 8'h00}; // ROR acc
			8'h6b: return '{mode_imm, access_none, 8'h00}; // ARR imm
			8'h6c: return '{mode_ind, access_none, 8'h00}; // JMP ind
			8'h6d: return '{mode_abs, access_read, 8'h00}; // ADC abs
			8'h6e: return '{mode_abs, access_rmw, 8'h00}; // ROR abs
			8'h6f: return '{mode_abs, access_rmw, 8'h00}; // RRA abs
			8'h70: return '{mode_rel, access_none, 8'h00}; // BVS rel
			8'h71: return '{mode_idy, access_read, 8'h61}; // ADC idy
			8'h72: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h73: return '{mode_idy, access_rmw, 8'h63}; // RRA idy
			8'h74: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'h75: return '{mode_zpx, access_read, 8'h00}; // ADC zpx
			8'h76: return '{mode_zpx, access_rmw, 8'h00}; // ROR zpx
			8'h77: return '{mode_zpx, access_rmw, 8'h00}; // RRA zpx
			8'h78: return '{mode_imp, access_none, 8'h00}; // SEI imp
			8'h79: return '{mode_aby, access_read, 8'h6d}; // ADC aby
			8'h7a: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'h7b: return '{mode_aby, access_rmw, 8'h6f}; // RRA aby
			8'h7c: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'h7d: return '{mode_abx, access_read, 8'h6d}; // ADC abx
			8'h7e: return '{mode_abx, access_rmw, 8'h6e}; // ROR abx
			8'h7f: return '{mode_abx, access_rmw, 8'h6f}; // RRA abx
			8'h80: return '{mode_imm, access_none, 8'h00}; // NOP imm
			8'h81: return '{mode_xid, access_write, 8'h00}; // STA xid
			8'h82: return '{mode_imm, access_none, 8'h00}; // NOP imm
			8'h83: return '{mode_xid, access_write, 8'h00}; // SAX xid
			8'h84: return '{mode_zpg, access_write, 8'h00}; // STY zpg
			8'h85: return '{mode_zpg, access_write, 8'h00}; // STA zpg
			8'h86: return '{mode_zpg, access_write, 8'h00}; // STX zpg
			8'h87: return '{mode_zpg, access_write, 8'h00}; // SAX zpg
			8'h88: return '{mode_imp, access_none, 8'h00}; // DEY imp
			8'h89: return '{mode_imm, access_none, 8'h00}; // NOP imm
			8'h8a: return '{mode_imp, access_none, 8'h00}; // TXA imp
			8'h8b: return '{mode_none, access_none, 8'h00}; // ANE imm
			8'h8c: return '{mode_abs, access_write, 8'h00}; // STY abs
			8'h8d: return '{mode_abs, access_write, 8'h00}; // STA abs
			8'h8e: return '{mode_abs, access_write, 8'h00}; // STX abs
			8'h8f: return '{mode_abs, access_write, 8'h00}; // SAX abs
			8'h90: return '{mode_rel, access_none, 8'h00}; // BCC rel
			8'h91: return '{mode_idy, access_write, 8'h81}; // STA idy
			8'h92: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'h93: return '{mode_none, access_none, 8'h00}; // SHA idy
			8'h94: return '{mode_zpx, access_write, 8'h00}; // STY zpx
			8'h95: return '{mode_zpx, access_write, 8'h00}; // STA zpx
			8'h96: return '{mode_zpy, access_write, 8'h00}; // STX zpy
			8'h97: return '{mode_zpy, access_write, 8'h00}; // SAX zpy
			8'h98: return '{mode_imp, access_none, 8'h00}; // TYA imp
			8'h99: return '{mode_aby, access_write, 8'h8d}; // STA aby
			8'h9a: return '{mode_imp, access_none, 8'h00}; // TXS imp
			8'h9b: return '{mode_none, access_none, 8'h00}; // TAS aby
			8'h9c: return '{mode_none, access_none, 8'h00}; // SHY abx
			8'h9d: return '{mode_abx, access_write, 8'h8d}; // STA abx
			8'h9e: return '{mode_none, access_none, 8'h00}; // SHX aby
			8'h9f: return '{mode_none, access_none, 8'h00}; // SHA aby
			8'ha0: return '{mode_imm, access_none, 8'h00}; // LDY imm
			8'ha1: return '{mode_xid, access_read, 8'h00}; // LDA xid
			8'ha2: return '{mode_imm, access_none, 8'h00}; // LDX imm
			8'ha3: return '{mode_xid, access_read, 8'h00}; // LAX xid
			8'ha4: return '{mode_zpg, access_read, 8'h00}; // LDY zpg
			8'ha5: return '{mode_zpg, access_read, 8'h00}; // LDA zpg
			8'ha6: return '{mode_zpg, access_read, 8'h00}; // LDX zpg
			8'ha7: return '{mode_zpg, access_read, 8'h00}; // LAX zpg
			8'ha8: return '{mode_imp, access_none, 8'h00}; // TAY imp
			8'ha9: return '{mode_imm, access_none, 8'h00}; // LDA imm
			8'haa: return '{mode_imp, access_none, 8'h00}; // TAX imp
			8'hab: return '{mode_imm, access_none, 8'h00}; // LXA imm
			8'hac: return '{mode_abs, access_read, 8'h00}; // LDY abs
			8'had: return '{mode_abs, access_read, 8'h00}; // LDA abs
			8'hae: return '{mode_abs, access_read, 8'h00}; // LDX abs
			8'haf: return '{mode_abs, access_read, 8'h00}; // LAX abs
			8'hb0: return '{mode_rel, access_none, 8'h00}; // BCS rel
			8'hb1: return '{mode_idy, access_read, 8'ha1}; // LDA idy
			8'hb2: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'hb3: return '{mode_idy, access_read, 8'ha3}; // LAX idy
			8'hb4: return '{mode_zpx, access_read, 8'h00}; // LDY zpx
			8'hb5: return '{mode_zpx, access_read, 8'h00}; // LDA zpx
			8'hb6: return '{mode_zpy, access_read, 8'h00}; // LDX zpy
			8'hb7: return '{mode_zpy, access_read, 8'h00}; // LAX zpy
			8'hb8: return '{mode_imp, access_none, 8'h00}; // CLV imp
			8'hb9: return '{mode_aby, access_read, 8'had}; // LDA aby
			8'hba: return '{mode_imp, access_none, 8'h00}; // TSX imp
			8'hbb: return '{mode_none, access_none, 8'h00}; // LAS aby
			8'hbc: return '{mode_abx, access_read, 8'hac}; // LDY abx
			8'hbd: return '{mode_abx, access_read, 8'had}; // LDA abx
			8'hbe: return '{mode_aby, access_read, 8'hae}; // LDX aby
			8'hbf: return '{mode_aby, access_read, 8'haf}; // LAX aby
			8'hc0: return '{mode_imm, access_none, 8'h00}; // CPY imm
			8'hc1: return '{mode_xid, access_read, 8'h00}; // CMP xid
			8'hc2: return '{mode_imm, access_none, 8'h00}; // NOP imm
			8'hc3: return '{mode_xid, access_rmw, 8'h00}; // DCP xid
			8'hc4: return '{mode_zpg, access_read, 8'h00}; // CPY zpg
			8'hc5: return '{mode_zpg, access_read, 8'h00}; // CMP zpg
			8'hc6: return '{mode_zpg, access_rmw, 8'h00}; // DEC zpg
			8'hc7: return '{mode_zpg, access_rmw, 8'h00}; // DCP zpg
			8'hc8: return '{mode_imp, access_none, 8'h00}; // INY imp
			8'hc9: return '{mode_imm, access_none, 8'h00}; // CMP imm
			8'hca: return '{mode_imp, access_none, 8'h00}; // DEX imp
			8'hcb: return '{mode_imm, access_none, 8'h00}; // SBX imm
			8'hcc: return '{mode_abs, access_read, 8'h00}; // CPY abs
			8'hcd: return '{mode_abs, access_read, 8'h00}; // CMP abs
			8'hce: return '{mode_abs, access_rmw, 8'h00}; // DEC abs
			8'hcf: return '{mode_abs, access_rmw, 8'h00}; // DCP abs
			8'hd0: return '{mode_rel, access_none, 8'h00}; // BNE rel
			8'hd1: return '{mode_idy, access_read, 8'hc1}; // CMP idy
			8'hd2: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'hd3: return '{mode_idy, access_rmw, 8'hc3}; // DCP idy
			8'hd4: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'hd5: return '{mode_zpx, access_read, 8'h00}; // CMP zpx
			8'hd6: return '{mode_zpx, access_rmw, 8'h00}; // DEC zpx
			8'hd7: return '{mode_zpx, access_rmw, 8'h00}; // DCP zpx
			8'hd8: return '{mode_imp, access_none, 8'h00}; // CLD imp
			8'hd9: return '{mode_aby, access_read, 8'hcd}; // CMP aby
			8'hda: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'hdb: return '{mode_aby, access_rmw, 8'hcf}; // DCP aby
			8'hdc: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'hdd: return '{mode_abx, access_read, 8'hcd}; // CMP abx
			8'hde: return '{mode_abx, access_rmw, 8'hce}; // DEC abx
			8'hdf: return '{mode_abx, access_rmw, 8'hcf}; // DCP abx
			8'he0: return '{mode_imm, access_none, 8'h00}; // CPX imm
			8'he1: return '{mode_xid, access_read, 8'h00}; // SBC xid
			8'he2: return '{mode_imm, access_none, 8'h00}; // NOP imm
			8'he3: return '{mode_xid, access_rmw, 8'h00}; // ISC xid
			8'he4: return '{mode_zpg, access_read, 8'h00}; // CPX zpg
			8'he5: return '{mode_zpg, access_read, 8'h00}; // SBC zpg
			8'he6: return '{mode_zpg, access_rmw, 8'h00}; // INC zpg
			8'he7: return '{mode_zpg, access_rmw, 8'h00}; // ISC zpg
			8'he8: return '{mode_imp, access_none, 8'h00}; // INX imp
			8'he9: return '{mode_imm, access_none, 8'h00}; // SBC imm
			8'hea: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'heb: return '{mode_imm, access_none, 8'h00}; // USBC imm
			8'hec: return '{mode_abs, access_read, 8'h00}; // CPX abs
			8'hed: return '{mode_abs, access_read, 8'h00}; // SBC abs
			8'hee: return '{mode_abs, access_rmw, 8'h00}; // INC abs
			8'hef: return '{mode_abs, access_rmw, 8'h00}; // ISC abs
			8'hf0: return '{mode_rel, access_none, 8'h00}; // BEQ rel
			8'hf1: return '{mode_idy, access_read, 8'he1}; // SBC idy
			8'hf2: return '{mode_none, access_none, 8'h00}; // JAM ___
			8'hf3: return '{mode_idy, access_rmw, 8'he3}; // ISC idy
			8'hf4: return '{mode_zpx, access_read, 8'h00}; // NOP zpx
			8'hf5: return '{mode_zpx, access_read, 8'h00}; // SBC zpx
			8'hf6: return '{mode_zpx, access_rmw, 8'h00}; // INC zpx
			8'hf7: return '{mode_zpx, access_rmw, 8'h00}; // ISC zpx
			8'hf8: return '{mode_imp, access_none, 8'h00}; // SED imp
			8'hf9: return '{mode_aby, access_read, 8'hed}; // SBC aby
			8'hfa: return '{mode_imp, access_none, 8'h00}; // NOP imp
			8'hfb: return '{mode_aby, access_rmw, 8'hef}; // ISC aby
			8'hfc: return '{mode_abx, access_read, 8'h0c}; // NOP abx
			8'hfd: return '{mode_abx, access_read, 8'hed}; // SBC abx
			8'hfe: return '{mode_abx, access_rmw, 8'hee}; // INC abx
			8'hff: return '{mode_abx, access_rmw, 8'hef}; // ISC abx
		endcase
	endfunction

endpackage
