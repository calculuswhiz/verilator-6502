package scripts

// From the top: odin run -file ./scripts/generateOpcodeConstants.odin

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strings"

@(private = "file")
Opcode :: struct {
	name:  string,
	value: string,
}

main :: proc() {
	script_dir :=
		os.get_executable_directory(context.allocator) or_else fmt.panicf(
			"Cannot get executable dir",
		)

	// Read cpu_states.cfg
	config_path :=
		filepath.join({script_dir, "scripts/cpu_states.cfg"}) or_else panic("Could not join")
	config_data :=
		os.read_entire_file_from_path(config_path, context.allocator) or_else fmt.panicf(
			"Failed to get data %s",
			config_path,
		)
	defer delete(config_data)

	config_str := string(config_data)
	lines := strings.split(config_str, "\n")
	defer delete(lines)

	// Parse opcodes and handle duplicates
	parsed := make([dynamic]Opcode)
	seen_already := make(map[string]int)
	defer delete(parsed)
	defer delete(seen_already)

	for line in lines {
		trimmed := strings.trim(line, " \t\r\n")

		// Skip comments and empty lines
		if len(trimmed) == 0 || strings.starts_with(trimmed, "#") {
			continue
		}

		// Split by whitespace
		parts := strings.fields(trimmed)
		if len(parts) < 2 {
			continue
		}

		name := parts[0]
		value := parts[1]

		opcode_name := name
		if name in seen_already {
			times := seen_already[name] + 1
			opcode_name = fmt.aprintf("%v_%v", name, times)
			seen_already[name] = times
		} else {
			seen_already[name] = 0
		}

		append(&parsed, Opcode{opcode_name, value})
	}

	// Generate Verilog SystemVerilog header file
	generate_sverilog(parsed, script_dir)

	// Generate Odin constants file
	generate_odin(parsed, script_dir)

	// Generate TOML filter file
	generate_toml(parsed, script_dir)

	// Generate per-opcode addressing mode and access from the opcode table
	generate_opcode_info(script_dir)

	fmt.println("Opcode constants generated successfully!")
}

generate_sverilog :: proc(parsed: [dynamic]Opcode, script_dir: string) {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)

	strings.write_string(
		&sb,
		"/* GENERATED (generateOpcodeConstants.odin) from scripts/cpu_states.cfg - DO NOT EDIT */\n",
	)
	strings.write_string(
		&sb,
		"// Every control state. States below $100 are named after their opcode.\n",
	)
	strings.write_string(&sb, "package cpu_state_pkg;\n\n")
	strings.write_string(&sb, "\ttypedef enum logic [11:0] {\n")

	for opcode, i in parsed {
		if i > 0 {
			strings.write_string(&sb, ",\n")
		}
		fmt.sbprintf(&sb, "\t\t%v = 12'h%v", opcode.name, opcode.value)
	}

	strings.write_string(&sb, "\n\t} cpu_state_t;\n\n")
	strings.write_string(
		&sb,
		`	// The state named after an opcode
	function automatic cpu_state_t opcode_state(logic [7:0] opcode);
		return cpu_state_t'({4'h0, opcode});
	endfunction

	/* verilator lint_off UNUSEDSIGNAL */
	// Each reads only part of the state
	// Whether a state is named after an opcode (one below $100)
	function automatic logic is_opcode_state(cpu_state_t state);
		return state[11:8] == 4'h0;
	endfunction

	// The opcode a state is named after. Only meaningful for opcode states.
	function automatic logic [7:0] opcode_of(cpu_state_t state);
		return state[7:0];
	endfunction
	/* verilator lint_on UNUSEDSIGNAL */

endpackage
`,
	)

	output_path :=
		filepath.join({script_dir, "verilog/pkg/cpu_state_pkg.sv"}) or_else panic("Cannot join")
	os.write_entire_file(output_path, sb.buf[:]) or_else panic("Cannot write")
}

generate_odin :: proc(parsed: [dynamic]Opcode, script_dir: string) {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)

	strings.write_string(&sb, "package PcState\n")
	strings.write_string(&sb, "/* GENERATED (generateOpcodeConstants.odin) - DO NOT EDIT */\n")

	for opcode in parsed {
		fmt.sbprintf(&sb, "%v :: 0x%v\n", opcode.name, opcode.value)
	}

	output_path :=
		filepath.join({script_dir, "tests/odin/Lib6502/PcState/PcState.odin"}) or_else panic("Cannot join")
	os.write_entire_file(output_path, sb.buf[:]) or_else panic("Cannot write")
}

generate_toml :: proc(parsed: [dynamic]Opcode, script_dir: string) {
	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)

	strings.write_string(&sb, "# Please add more if you update cpu_state_pkg.sv\n")
	strings.write_string(
		&sb,
		"# On mac, copy to ~/Library/Application Support/org.surfer-project.surfer/mappings\n",
	)

	for opcode in parsed {
		fmt.sbprintf(&sb, "0x%v %v\n", opcode.value, opcode.name)
	}

	output_path :=
		filepath.join({script_dir, "filters/6502-state.toml"}) or_else panic("Cannot join")
	os.write_entire_file(output_path, sb.buf[:]) or_else panic("Cannot write")

	when ODIN_OS == .Darwin {
		home_dir, home_dir_err := os.user_home_dir(context.allocator)
		if home_dir_err != nil {
			fmt.eprintln("No home directory", home_dir_err)
		}
		join, _ := filepath.join(
			{
				home_dir,
				"/Library/Application Support/org.surfer-project.surfer/mappings/6502-state.toml",
			},
		)
		writeResult := os.write_entire_file(join, sb.buf[:])
		if writeResult != nil {
			fmt.eprintln("Cannot write surfer file. Do you have surfer installed?", writeResult)
		}
		fmt.println(
			"Wrote to '~/Library/Application Support/org.surfer-project.surfer/mappings/6502-state.toml'",
		)
	}
}

// Instructions that store their operand
@(private = "file")
WRITES :: []string{"STA", "STX", "STY", "SAX", "SHA", "SHX", "SHY", "TAS"}
// Instructions that read, modify and write back their operand (unless it's A)
@(private = "file")
READ_MODIFY_WRITES :: []string {
	"ASL", "LSR", "ROL", "ROR", "INC", "DEC", "SLO", "RLA", "SRE", "RRA", "DCP", "ISC",
}
// Instructions that never touch the memory their operand points at
@(private = "file")
NO_ACCESS :: []string{"JMP", "JSR"}
// Not implemented: they decode to the ERROR state
@(private = "file")
NOT_IMPLEMENTED :: []string{"JAM", "SHA", "SHX", "SHY", "TAS", "LAS"}

@(private = "file")
Opcode_Entry :: struct {
	mnemonic: string,
	mode:     string,
	// The table's own cell, e.g. "ASL acc"
	source:   string,
}

@(private = "file")
contains :: proc(list: []string, s: string) -> bool {
	for item in list {
		if item == s {
			return true
		}
	}
	return false
}

// Writes verilog/pkg/opcode_info_pkg.sv: for every opcode, its addressing mode,
// what it does with its operand, and the opcode that redoes an indexed access
// once the page is fixed. control_state.sv derives its transitions from these.
generate_opcode_info :: proc(script_dir: string) {
	table_path :=
		filepath.join({script_dir, "scripts/6502_opcode_table.csv"}) or_else panic("Cannot join")
	table_data :=
		os.read_entire_file_from_path(table_path, context.allocator) or_else fmt.panicf(
			"Failed to read %s",
			table_path,
		)
	defer delete(table_data)

	entries: [256]Opcode_Entry
	row := 0
	for line in strings.split_lines(string(table_data)) {
		trimmed := strings.trim(line, " \t\r")
		if len(trimmed) == 0 {
			continue
		}
		cells := strings.split(trimmed, ",")
		if len(cells) != 16 || row >= 16 {
			fmt.panicf("%s: expected 16 rows of 16 cells", table_path)
		}
		for cell, col in cells {
			parts := strings.fields(cell)
			mode := parts[1]
			switch mode {
			case "acc":
				mode = "imp"
			case "___":
				mode = "none"
			}
			if contains(NOT_IMPLEMENTED, parts[0]) {
				mode = "none"
			}
			entries[row * 16 + col] = {parts[0], mode, strings.trim_space(cell)}
		}
		row += 1
	}

	access_of :: proc(e: Opcode_Entry) -> string {
		switch e.mode {
		case "none", "imp", "imm", "rel":
			return "access_none"
		}
		switch {
		case contains(NO_ACCESS, e.mnemonic):
			return "access_none"
		case contains(WRITES, e.mnemonic):
			return "access_write"
		case contains(READ_MODIFY_WRITES, e.mnemonic):
			return "access_rmw"
		}
		return "access_read"
	}

	// abs,X / abs,Y / (zp),Y redo their access as the same instruction's
	// abs or (zp,X) opcode, which reads or writes the fixed-up address
	fixup_of :: proc(entries: ^[256]Opcode_Entry, e: Opcode_Entry) -> int {
		target: string
		switch e.mode {
		case "abx", "aby":
			target = "abs"
		case "idy":
			target = "xid"
		case:
			return 0
		}
		for other, op in entries {
			if other.mnemonic == e.mnemonic && other.mode == target {
				return op
			}
		}
		fmt.panicf("No %v %v to fix up %v %v", e.mnemonic, target, e.mnemonic, e.mode)
	}

	sb := strings.builder_make()
	defer strings.builder_destroy(&sb)

	strings.write_string(
		&sb,
		`/* GENERATED (generateOpcodeConstants.odin) from scripts/6502_opcode_table.csv - DO NOT EDIT */
// Addressing mode and memory access of every opcode. control_state.sv
// derives its transitions from these.
package opcode_info_pkg;

	// How an opcode reaches its operand. Accumulator ops count as implied.
	typedef enum logic [3:0] {
		mode_none, // Not implemented: JAM and the unstable SHA/SHX/SHY/TAS/LAS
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
`,
	)
	for e, op in entries {
		fmt.sbprintf(
			&sb,
			"\t\t\t8'h%02x: return '{{mode_%v, %v, 8'h%02x}}; // %v\n",
			op,
			e.mode,
			access_of(e),
			fixup_of(&entries, e) if e.mode != "none" else 0,
			e.source,
		)
	}
	strings.write_string(&sb, "\t\tendcase\n\tendfunction\n\nendpackage\n")

	output_path :=
		filepath.join({script_dir, "verilog/pkg/opcode_info_pkg.sv"}) or_else panic("Cannot join")
	os.write_entire_file(output_path, sb.buf[:]) or_else panic("Cannot write")
}
