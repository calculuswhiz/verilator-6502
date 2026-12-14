package topLevel

/*
Runs a 6502 test program whose expectations live in the program's own comments.

	lda #$00        ; expect A=$00 P=Z
	sta $0200       ; expect [$0200]=$00 ; anything after a second `;` is a note
	bcs target      ; expect PC=target cycles=4

Each `; expect` line is checked right after that instruction finishes, every
time it executes. Supported checks (separate with spaces or commas):

	A= X= Y= S=   register value
	PC=           address of the next instruction
	P=            flag letters from NV-BDIZC that are set (`-` for none), or a
	              number for the whole byte. Bit 5 is always 1 and implied.
	[addr]=       memory byte
	cycles=       cycle count for this instruction, with any stalled cycles
	int=          NMI or IRQ: that interrupt is taken right after this
	              instruction. Without it, no interrupt may be taken.

These don't check anything, but drive the interrupt and RDY lines. N counts
cycles from 1, this instruction's opcode fetch, and may run past its end:

	nmi@N         NMI low during cycle N only
	irq@N         IRQ low from cycle N on
	irq_off@N     IRQ high from cycle N on
	stall@N       RDY low from cycle N on, so the CPU stops at its next read
	resume@N      RDY high from cycle N on

The runner checks each interrupt itself: 7 cycles, the return address and P
(with B clear) pushed, I set, and the right vector loaded.

Values are $hex, %binary, decimal, or a label (optionally label+n / label-n).

Every instruction's cycle count is checked against the opcode table
(scripts/6502_opcode_cycles.csv), including branch-taken and page-cross
penalties and cycles stalled by RDY, so `cycles=` is only needed to override
that.

Every read-modify-write on memory (ASL ROL LSR ROR INC DEC SLO RLA SRE RRA
DCP ISC) must also write its target twice, as the NMOS 6502 does: first the
unchanged value, then the result.

Every indexed instruction (abs,X abs,Y (zp),Y) that crosses a page, or that
writes, must first read the address it gets before fixing the high byte. On the
NES that can be a PPU or APU register, which notices.

The program ends when an instruction jumps to itself (e.g. `trap: jmp trap`).

Don't put `:` anywhere in a comment: xa treats it as a statement separator.

Instruction boundaries come from the CPU's `dbg_sync` output (high on opcode
fetch cycles). Each run also writes `vcd_out/<name>_test.vcd`.
*/

import "../../LibVerilator/Verilated"
import "../../LibVerilator/VerilatedContext"
import "../../LibVerilator/VerilatedVcdC"
import "../../TestMap"
import "core:fmt"
import "base:runtime"
import "core:mem/virtual"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:sync"
import "core:testing"

@(private = "file")
ROM_DIR :: "6502-code/ROM/"
@(private = "file")
OUT_DIR :: "./obj_dir/"
@(private = "file")
CYCLE_TABLE_PATH :: "./scripts/6502_opcode_cycles.csv"
// Longest real instruction is 8 cycles; anything past this is a hang. Stalled
// cycles don't count.
@(private = "file")
MAX_INSTRUCTION_CYCLES :: 16
@(private = "file")
MAX_STALLED_CYCLES :: 1_000
@(private = "file")
MAX_INSTRUCTIONS :: 10_000
// Extra trips around the final `jmp trap` so waveforms don't end abruptly.
@(private = "file")
TRAP_PADDING :: 2

@(private = "file")
Check_Kind :: enum {
	A,
	X,
	Y,
	S,
	P,
	PC,
	Mem,
	Cycles,
	Int,
	Nmi_Pulse,
	Irq_Low,
	Irq_High,
	Rdy_Low,
	Rdy_High,
}

@(private = "file")
Interrupt :: enum {
	None,
	NMI,
	IRQ,
}

// An interrupt line change at a cycle of the whole run
@(private = "file")
Line_Event :: struct {
	cycle: int,
	kind:  Check_Kind,
}

@(private = "file")
Check :: struct {
	kind:  Check_Kind,
	addr:  u16,
	value: int,
}

@(private = "file")
Line_Expect :: struct {
	line:   int,
	checks: [dynamic]Check,
	hits:   int,
}

// One cycle's memory write, and what that address held just before it
@(private = "file")
Bus_Write :: struct {
	addr:   u16,
	value:  u8,
	before: u8,
}

@(private = "file")
Opcode_Info :: struct {
	mnemonic: string,
	mode:     string,
	cycles:   int,
	// `*` in the table: +1 on page cross (indexed reads) or branch rules.
	variable: bool,
}

@(private = "file")
Asm_Program :: struct {
	asm_path:     string,
	source_lines: []string,
	labels:       map[string]u16,
	// Instruction start address -> 1-based line in the test's own .asm file
	addr_to_line: map[u16]int,
	expects:      map[int]^Line_Expect,
}

// process_start isn't thread-safe and the test runner is multi-threaded.
@(private = "file")
exec_mutex: sync.Mutex

@(private = "file")
cycle_table: [256]Opcode_Info
@(private = "file")
cycle_table_once: sync.Once

/** Assemble `6502-code/ROM/<name>.test.asm`, run it, and check its `; expect` comments. */
run_asm_test :: proc(t: ^testing.T, name: string) {
	arena: virtual.Arena
	_ = virtual.arena_init_growing(&arena)
	defer virtual.arena_destroy(&arena)
	context.allocator = virtual.arena_allocator(&arena)

	sync.once_do(&cycle_table_once, load_cycle_table)

	prog: Asm_Program
	prog.asm_path = fmt.aprintf("%s%s.test.asm", ROM_DIR, name)
	rom_path := fmt.aprintf("%s%s.test.o65", OUT_DIR, name)
	list_path := fmt.aprintf("%s%s.test.lst", OUT_DIR, name)
	label_path := fmt.aprintf("%s%s.test.lbl", OUT_DIR, name)
	vcd_path := fmt.aprintf("./vcd_out/%s_test.vcd", name)

	if !assemble(t, prog.asm_path, rom_path, list_path, label_path) do return
	if !load_labels(t, &prog, label_path) do return
	if !load_listing(t, &prog, list_path) do return
	if !load_expectations(t, &prog) do return

	buffer: [0x1_0000]u8
	rom, rom_err := os.read_entire_file(rom_path, context.allocator)
	if rom_err != nil {
		fail(t, "can't read %s: %v", rom_path, rom_err)
		return
	}
	copy(buffer[:], rom)
	test_map := TestMap.init_map(&buffer, STANDARD_PROGRAM_ROM_ADDR)

	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)
	Verilated.traceEverOn(true)

	top := create()
	defer destroy(top)
	p := ports(top)

	vcd_out := VerilatedVcdC.VerilatedVcd_create()
	trace(top, vcd_out, 99)
	VerilatedVcdC.VerilatedVcd_open(vcd_out, strings.clone_to_cstring(vcd_path))
	defer VerilatedVcdC.VerilatedVcd_destroy(vcd_out)

	counter := reset(t, top, test_map, vcd_out, true)

	trap_laps := 0
	writes: [dynamic]Bus_Write
	// The address on the bus in each cycle of the instruction
	addresses: [dynamic]u16
	now := 0
	events: [dynamic]Line_Event
	// What the last instruction said comes next, and where it was
	expected_int := Interrupt.None
	last_pc := p.dbg_PC_out^
	for _ in 0 ..< MAX_INSTRUCTIONS {
		pc := p.dbg_PC_out^
		if p.dbg_sync^ != 1 {
			fail(t, "%s: not at an opcode fetch (PC=$%04x)", asm_location(&prog, pc), pc)
			return
		}
		x, y := p.dbg_X_out^, p.dbg_Y_out^
		s, flags := p.dbg_S_out^, p.dbg_P_out^

		interrupted := p.dbg_interrupt^ == 1
		if interrupted != (expected_int != .None) {
			fail(
				t,
				"%s: `%s`: expected interrupt %v next, but %s",
				asm_location(&prog, last_pc),
				source_of(&prog, last_pc),
				expected_int,
				"one was taken" if interrupted else "none was taken",
			)
			return
		}

		line_expect: ^Line_Expect
		has_expect := false
		if line, ok := prog.addr_to_line[pc]; ok && !interrupted {
			line_expect, has_expect = prog.expects[line]
		}
		taken_int := expected_int
		if !interrupted {
			expected_int = .None
			last_pc = pc
		}
		if has_expect {
			for c in line_expect.checks {
				#partial switch c.kind {
				case .Int:
					expected_int = Interrupt(c.value)
				case .Nmi_Pulse, .Irq_Low, .Irq_High, .Rdy_Low, .Rdy_High:
					append(&events, Line_Event{now + c.value - 1, c.kind})
				}
			}
		}

		cycles, stalls := 0, 0
		clear(&writes)
		clear(&addresses)
		for {
			// The bus outputs now are what this cycle writes to memory
			if p.mem_rw^ == 0 {
				addr := p.mem_address^
				append(&writes, Bus_Write{addr, p.mem_wdata^, TestMap.read_map(test_map, addr)})
			}
			p.nmi_n^ = 1
			for e in events {
				if e.cycle != now do continue
				#partial switch e.kind {
				case .Nmi_Pulse:
					p.nmi_n^ = 0
				case .Irq_Low:
					p.irq_n^ = 0
				case .Irq_High:
					p.irq_n^ = 1
				case .Rdy_Low:
					p.rdy^ = 0
				case .Rdy_High:
					p.rdy^ = 1
				}
			}
			stalled := p.rdy^ == 0 && p.mem_rw^ == 1
			if !stalled do append(&addresses, p.mem_address^)
			run_n_cycles(1, top, test_map, vcd_out, &counter, true)
			cycles += 1
			now += 1
			if stalled do stalls += 1
			// A stalled opcode fetch is still at its own sync
			if p.dbg_sync^ == 1 && !stalled do break
			if cycles - stalls >= MAX_INSTRUCTION_CYCLES || stalls >= MAX_STALLED_CYCLES {
				fail(
					t,
					"%s: `%s` never finished (no opcode fetch after %d cycles, state=$%03x)",
					asm_location(&prog, pc),
					source_of(&prog, pc),
					cycles,
					p.dbg_state_out^,
				)
				return
			}
		}

		next_pc := p.dbg_PC_out^
		if interrupted {
			check_interrupt(t, &prog, test_map, last_pc, taken_int, pc, s, flags, p.dbg_P_out^, next_pc, cycles - stalls, writes[:])
			expected_int = .None
			continue
		}

		cycle_override := -1
		if has_expect {
			for c in line_expect.checks {
				if c.kind == .Cycles do cycle_override = c.value
			}
		}
		// `cycles=` counts the stalled ones. The table doesn't know about them.
		if cycle_override < 0 do cycles -= stalls
		check_cycles(t, &prog, test_map, pc, next_pc, x, y, cycles, cycle_override)
		check_rmw_writes(t, &prog, test_map, pc, writes[:])
		check_dummy_read(t, &prog, test_map, pc, x, y, addresses[:])
		if has_expect {
			line_expect.hits += 1
			run_checks(t, &prog, top, test_map, pc, line_expect)
		}

		if next_pc == pc {
			trap_laps += 1
			if trap_laps > TRAP_PADDING do break
		}
	}

	if trap_laps == 0 {
		fail(t, "%s: ran %d instructions without reaching a `jmp` to itself", prog.asm_path, MAX_INSTRUCTIONS)
	}

	for line, e in prog.expects {
		if e.hits == 0 {
			fail(t, "%s:%d: expectation never reached (instruction didn't run)", prog.asm_path, line)
		}
	}
}

@(private = "file")
assemble :: proc(t: ^testing.T, asm_path, rom_path, list_path, label_path: string) -> bool {
	sync.mutex_lock(&exec_mutex)
	state, stdout, stderr, err := os.process_exec(
		{command = {"xa", "-o", rom_path, "-P", list_path, "-l", label_path, asm_path}},
		context.allocator,
	)
	sync.mutex_unlock(&exec_mutex)

	if err != nil {
		fail(t, "couldn't run xa: %v", err)
		return false
	}
	if !state.success || state.exit_code != 0 {
		fail(t, "xa failed on %s:\n%s%s", asm_path, string(stdout), string(stderr))
		return false
	}
	return true
}

@(private = "file")
load_labels :: proc(t: ^testing.T, prog: ^Asm_Program, label_path: string) -> bool {
	data, err := os.read_entire_file(label_path, context.allocator)
	if err != nil {
		fail(t, "can't read %s: %v", label_path, err)
		return false
	}
	// Each line: `name, 0xADDR, ...`
	for line in strings.split_lines(string(data)) {
		parts := strings.split(line, ",")
		if len(parts) < 2 do continue
		addr, ok := strconv.parse_u64_maybe_prefixed(strings.trim_space(parts[1]))
		if !ok do continue
		prog.labels[strings.trim_space(parts[0])] = u16(addr)
	}
	return true
}

// Listing lines look like `   50 A:8000  69 00        adc #$00`. A line with
// no address is the name of the file the following lines come from.
@(private = "file")
load_listing :: proc(t: ^testing.T, prog: ^Asm_Program, list_path: string) -> bool {
	data, err := os.read_entire_file(list_path, context.allocator)
	if err != nil {
		fail(t, "can't read %s: %v", list_path, err)
		return false
	}

	main_file := ""
	in_main := false
	for raw in strings.split_lines(string(data)) {
		line := strings.trim_space(raw)
		if line == "" do continue

		colon := strings.index(line, " A:")
		if colon < 0 {
			if main_file == "" do main_file = line
			in_main = line == main_file
			continue
		}
		if !in_main do continue

		line_no, ok_line := strconv.parse_int(strings.trim_space(line[:colon]), 10)
		rest := line[colon + len(" A:"):]
		if !ok_line || len(rest) < 7 do continue
		addr, ok_addr := strconv.parse_u64_of_base(rest[:4], 16)
		// Bytes, if any, start two spaces after the address.
		has_bytes := rest[4:6] == "  " && is_hex_digit(rest[6])
		if !ok_addr || !has_bytes do continue

		if u16(addr) not_in prog.addr_to_line {
			prog.addr_to_line[u16(addr)] = line_no
		}
	}
	if main_file == "" {
		fail(t, "%s: unexpected listing format", list_path)
		return false
	}
	return true
}

@(private = "file")
load_expectations :: proc(t: ^testing.T, prog: ^Asm_Program) -> bool {
	data, err := os.read_entire_file(prog.asm_path, context.allocator)
	if err != nil {
		fail(t, "can't read %s: %v", prog.asm_path, err)
		return false
	}
	prog.source_lines = strings.split_lines(string(data))

	line_has_code := make(map[int]bool)
	for _, line in prog.addr_to_line do line_has_code[line] = true

	ok := true
	for src, i in prog.source_lines {
		line_no := i + 1
		semi := strings.index_byte(src, ';')
		if semi < 0 do continue
		comment := strings.trim_space(src[semi + 1:])
		if !strings.has_prefix(comment, "expect") do continue
		body := comment[len("expect"):]
		if note := strings.index_byte(body, ';'); note >= 0 do body = body[:note]

		if !line_has_code[line_no] {
			fail(t, "%s:%d: `expect` must be on an instruction line", prog.asm_path, line_no)
			ok = false
			continue
		}

		e := new(Line_Expect)
		e.line = line_no
		for tok in strings.fields(body) {
			tok := strings.trim(tok, ",")
			if tok == "" do continue
			c, parsed := parse_check(prog, tok)
			if !parsed {
				fail(t, "%s:%d: can't understand `%s`", prog.asm_path, line_no, tok)
				ok = false
				continue
			}
			append(&e.checks, c)
		}
		prog.expects[line_no] = e
	}
	return ok
}

@(private = "file")
parse_check :: proc(prog: ^Asm_Program, tok: string) -> (c: Check, ok: bool) {
	if at := strings.index_byte(tok, '@'); at > 0 {
		switch tok[:at] {
		case "nmi":
			c.kind = .Nmi_Pulse
		case "irq":
			c.kind = .Irq_Low
		case "irq_off":
			c.kind = .Irq_High
		case "stall":
			c.kind = .Rdy_Low
		case "resume":
			c.kind = .Rdy_High
		case:
			return
		}
		c.value = parse_value(prog, tok[at + 1:]) or_return
		return c, c.value >= 1
	}

	eq := strings.index_byte(tok, '=')
	if eq <= 0 do return
	key, val := tok[:eq], tok[eq + 1:]

	if strings.has_prefix(key, "[") && strings.has_suffix(key, "]") {
		addr := parse_value(prog, key[1:len(key) - 1]) or_return
		v := parse_value(prog, val) or_return
		if addr < 0 || addr > 0xffff || v < 0 || v > 0xff do return
		return {kind = .Mem, addr = u16(addr), value = v}, true
	}

	switch strings.to_upper(key, context.temp_allocator) {
	case "INT":
		switch val {
		case "NMI":
			return {kind = .Int, value = int(Interrupt.NMI)}, true
		case "IRQ":
			return {kind = .Int, value = int(Interrupt.IRQ)}, true
		}
		return
	case "A":
		c.kind = .A
	case "X":
		c.kind = .X
	case "Y":
		c.kind = .Y
	case "S":
		c.kind = .S
	case "PC":
		c.kind = .PC
		c.value = parse_value(prog, val) or_return
		return c, c.value >= 0 && c.value <= 0xffff
	case "P":
		c.kind = .P
		c.value = parse_flags(val) or_return
		return c, true
	case "CYCLES":
		c.kind = .Cycles
		c.value = parse_value(prog, val) or_return
		return c, c.value > 0
	case:
		return
	}
	c.value = parse_value(prog, val) or_return
	return c, c.value >= 0 && c.value <= 0xff
}

// `$ff`, `%1010`, `12`, `label`, `label+1`, `label-1`
@(private = "file")
parse_value :: proc(prog: ^Asm_Program, s: string) -> (value: int, ok: bool) {
	if s == "" do return
	for i := len(s) - 1; i > 0; i -= 1 {
		if s[i] == '+' || s[i] == '-' {
			base := parse_value(prog, s[:i]) or_return
			offset := parse_value(prog, s[i + 1:]) or_return
			return base + offset if s[i] == '+' else base - offset, true
		}
	}
	switch s[0] {
	case '$':
		v := strconv.parse_u64_of_base(s[1:], 16) or_return
		return int(v), true
	case '%':
		v := strconv.parse_u64_of_base(s[1:], 2) or_return
		return int(v), true
	case '0' ..= '9':
		return strconv.parse_int(s, 10)
	}
	addr := prog.labels[s] or_return
	return int(addr), true
}

@(private = "file")
FLAG_LETTERS :: "NV-BDIZC"

@(private = "file")
parse_flags :: proc(s: string) -> (value: int, ok: bool) {
	if s == "" do return
	if s[0] == '$' || s[0] == '%' || (s[0] >= '0' && s[0] <= '9') {
		v := parse_value(nil, s) or_return
		return v, v >= 0 && v <= 0xff
	}
	value = 0x20
	if s == "-" do return value, true
	for ch in s {
		bit := strings.index_rune(FLAG_LETTERS, ch)
		if bit < 0 || ch == '-' do return 0, false
		value |= 1 << uint(7 - bit)
	}
	return value, true
}

@(private = "file")
format_flags :: proc(p: u8) -> string {
	b := strings.builder_make(context.temp_allocator)
	for ch, i in FLAG_LETTERS {
		if ch == '-' do continue
		if p & (1 << uint(7 - i)) != 0 do strings.write_rune(&b, ch)
	}
	if strings.builder_len(b) == 0 do strings.write_rune(&b, '-')
	return fmt.tprintf("%s ($%02x)", strings.to_string(b), p)
}

@(private = "file")
run_checks :: proc(
	t: ^testing.T,
	prog: ^Asm_Program,
	top: VtopLevel,
	test_map: TestMap.Test_Map,
	pc: u16,
	e: ^Line_Expect,
) {
	p := ports(top)
	for c in e.checks {
		name, expected, actual: string
		switch c.kind {
		case .A, .X, .Y, .S:
			got: u8
			#partial switch c.kind {
			case .A:
				got = p.dbg_A_out^
			case .X:
				got = p.dbg_X_out^
			case .Y:
				got = p.dbg_Y_out^
			case .S:
				got = p.dbg_S_out^
			}
			if int(got) == c.value do continue
			name = fmt.tprint(c.kind)
			expected, actual = fmt.tprintf("$%02x", c.value), fmt.tprintf("$%02x", got)
		case .P:
			got := p.dbg_P_out^
			if int(got) == c.value do continue
			name = "P"
			expected, actual = format_flags(u8(c.value)), format_flags(got)
		case .PC:
			got := p.dbg_PC_out^
			if int(got) == c.value do continue
			name = "PC"
			expected, actual = fmt.tprintf("$%04x", c.value), fmt.tprintf("$%04x", got)
		case .Mem:
			got := TestMap.read_map(test_map, c.addr)
			if int(got) == c.value do continue
			name = fmt.tprintf("[$%04x]", c.addr)
			expected, actual = fmt.tprintf("$%02x", c.value), fmt.tprintf("$%02x", got)
		case .Cycles, .Int, .Nmi_Pulse, .Irq_Low, .Irq_High, .Rdy_Low, .Rdy_High:
			continue // handled by run_asm_test
		}
		fail(
			t,
			"%s: `%s`: %s expected %s, got %s",
			asm_location(prog, pc),
			source_of(prog, pc),
			name,
			expected,
			actual,
		)
	}
}

// Where an indexed instruction's operand points before and after adding the
// index. Not ok for the other modes, zero page ones included.
@(private = "file")
indexed_address :: proc(test_map: TestMap.Test_Map, pc: u16, x, y: u8) -> (base, indexed: u16, ok: bool) {
	operand := u16(TestMap.read_map(test_map, pc + 1))
	absolute := operand | u16(TestMap.read_map(test_map, pc + 2)) << 8
	switch cycle_table[TestMap.read_map(test_map, pc)].mode {
	case "abx":
		return absolute, absolute + u16(x), true
	case "aby":
		return absolute, absolute + u16(y), true
	case "izy":
		pointer :=
			u16(TestMap.read_map(test_map, operand)) |
			u16(TestMap.read_map(test_map, (operand + 1) & 0xff)) << 8
		return pointer, pointer + u16(y), true
	}
	return
}

@(private = "file")
crosses_page :: proc(a, b: u16) -> bool {
	return a & 0xff00 != b & 0xff00
}

@(private = "file")
check_cycles :: proc(
	t: ^testing.T,
	prog: ^Asm_Program,
	test_map: TestMap.Test_Map,
	pc, next_pc: u16,
	x, y: u8,
	actual, override: int,
) {
	opcode := TestMap.read_map(test_map, pc)
	info := cycle_table[opcode]
	expected := info.cycles
	why := ""

	if override > 0 {
		expected = override
		why = " (from cycles=)"
	} else if info.cycles <= 0 {
		fail(t, "%s: opcode $%02x has no cycle count in %s", asm_location(prog, pc), opcode, CYCLE_TABLE_PATH)
		return
	} else if info.variable {
		if info.mode == "rel" {
			if next_pc != pc + 2 {
				expected += 1
				why = " (branch taken)"
				if crosses_page(pc + 2, next_pc) {
					expected += 1
					why = " (branch taken, page crossed)"
				}
			}
		} else if base, indexed, ok := indexed_address(test_map, pc, x, y);
		   ok && crosses_page(base, indexed) {
			expected += 1
			why = " (page crossed)"
		}
	}

	if actual != expected {
		fail(
			t,
			"%s: `%s` took %d cycles, expected %d%s",
			asm_location(prog, pc),
			source_of(prog, pc),
			actual,
			expected,
			why,
		)
	}
}

// Indexing adds to the low byte first, and fixes the high byte a cycle later.
// Reads that cross a page, and all writes, read the unfixed address meanwhile.
@(private = "file")
check_dummy_read :: proc(
	t: ^testing.T,
	prog: ^Asm_Program,
	test_map: TestMap.Test_Map,
	pc: u16,
	x, y: u8,
	addresses: []u16,
) {
	info := cycle_table[TestMap.read_map(test_map, pc)]
	base, indexed, ok := indexed_address(test_map, pc, x, y)
	if !ok do return
	// Reads are the ones whose cycle count depends on crossing a page
	if info.variable && !crosses_page(base, indexed) do return

	// After the opcode, operand and, for (zp),Y, the pointer
	cycle := 5 if info.mode == "izy" else 4
	unfixed := base & 0xff00 | indexed & 0x00ff
	if len(addresses) <= cycle do return // check_cycles reports it
	if addresses[cycle - 1] != unfixed || addresses[cycle] != indexed {
		fail(
			t,
			"%s: `%s` should access $%04x then $%04x in cycles %d and %d, but accessed $%04x then $%04x",
			asm_location(prog, pc),
			source_of(prog, pc),
			unfixed,
			indexed,
			cycle,
			cycle + 1,
			addresses[cycle - 1],
			addresses[cycle],
		)
	}
}

// An interrupt pushes PC and P, sets I and jumps through its vector.
// `last_pc` is the instruction it came after, for the failure messages.
@(private = "file")
check_interrupt :: proc(
	t: ^testing.T,
	prog: ^Asm_Program,
	test_map: TestMap.Test_Map,
	last_pc: u16,
	kind: Interrupt,
	pc: u16,
	s, flags, flags_after: u8,
	next_pc: u16,
	cycles: int,
	writes: []Bus_Write,
) {
	location := asm_location(prog, last_pc)
	if cycles != 7 do fail(t, "%s: the %v after it took %d cycles, expected 7", location, kind, cycles)

	vector: u16 = 0xfffa if kind == .NMI else 0xfffe
	target := u16(TestMap.read_map(test_map, vector)) | u16(TestMap.read_map(test_map, vector + 1)) << 8
	if next_pc != target {
		fail(t, "%s: the %v after it went to $%04x, expected $%04x", location, kind, next_pc, target)
	}
	if flags_after != flags | 0x04 {
		fail(t, "%s: the %v after it left P = %s", location, kind, format_flags(flags_after))
	}

	pushed := [3]u8{u8(pc >> 8), u8(pc), flags & 0xef}
	if len(writes) != len(pushed) {
		fail(t, "%s: the %v after it wrote %d bytes, expected 3", location, kind, len(writes))
		return
	}
	for w, i in writes {
		addr := 0x0100 | u16(s - u8(i))
		if w.addr != addr || w.value != pushed[i] {
			fail(
				t,
				"%s: the %v after it pushed [$%04x]=$%02x, expected [$%04x]=$%02x",
				location,
				kind,
				w.addr,
				w.value,
				addr,
				pushed[i],
			)
		}
	}
}

// A read-modify-write on memory writes its target twice: the unchanged value
// while it modifies, then the result.
@(private = "file")
check_rmw_writes :: proc(
	t: ^testing.T,
	prog: ^Asm_Program,
	test_map: TestMap.Test_Map,
	pc: u16,
	writes: []Bus_Write,
) {
	info := cycle_table[TestMap.read_map(test_map, pc)]
	if info.mode == "imp" do return // the accumulator forms
	switch info.mnemonic {
	case "ASL", "ROL", "LSR", "ROR", "INC", "DEC", "SLO", "RLA", "SRE", "RRA", "DCP", "ISC":
	case:
		return
	}

	if len(writes) == 2 &&
	   writes[0].addr == writes[1].addr &&
	   writes[0].value == writes[0].before {
		return
	}

	b := strings.builder_make(context.temp_allocator)
	for w, i in writes {
		if i > 0 do strings.write_string(&b, ", ")
		fmt.sbprintf(&b, "[$%04x]=$%02x (was $%02x)", w.addr, w.value, w.before)
	}
	if len(writes) == 0 do strings.write_string(&b, "none")
	fail(
		t,
		"%s: `%s` should write the unchanged value, then the result, to one address. Writes: %s",
		asm_location(prog, pc),
		source_of(prog, pc),
		strings.to_string(b),
	)
}

// Rows are the high nibble, columns the low nibble: `LDA abx 4*`, `CLC 2`, `KIL`.
@(private = "file")
load_cycle_table :: proc() {
	// Shared by every test thread for the whole run, so it can't come from
	// the calling test's arena.
	context.allocator = runtime.heap_allocator()
	data, err := os.read_entire_file(CYCLE_TABLE_PATH, context.allocator)
	fmt.assertf(err == nil, "can't read %s: %v", CYCLE_TABLE_PATH, err)

	row := 0
	for line in strings.split_lines(string(data)) {
		if strings.trim_space(line) == "" do continue
		for cell, col in strings.split(line, ",") {
			parts := strings.fields(cell)
			if len(parts) == 0 || row * 16 + col > 0xff do continue
			info := Opcode_Info {
				mnemonic = parts[0],
				mode     = "imp",
			}
			if len(parts) >= 2 {
				last := parts[len(parts) - 1]
				info.variable = strings.has_suffix(last, "*")
				info.cycles, _ = strconv.parse_int(strings.trim_suffix(last, "*"), 10)
				if len(parts) == 3 do info.mode = parts[1]
			}
			cycle_table[row * 16 + col] = info
		}
		row += 1
	}
}

@(private = "file")
asm_location :: proc(prog: ^Asm_Program, pc: u16) -> string {
	if line, ok := prog.addr_to_line[pc]; ok {
		return fmt.tprintf("%s:%d", prog.asm_path, line)
	}
	return fmt.tprintf("%s ($%04x)", prog.asm_path, pc)
}

@(private = "file")
source_of :: proc(prog: ^Asm_Program, pc: u16) -> string {
	line, ok := prog.addr_to_line[pc]
	if !ok || line < 1 || line > len(prog.source_lines) do return "?"
	src := prog.source_lines[line - 1]
	if semi := strings.index_byte(src, ';'); semi >= 0 do src = src[:semi]
	return strings.trim_space(src)
}

@(private = "file")
is_hex_digit :: proc(c: u8) -> bool {
	return (c >= '0' && c <= '9') || (c >= 'a' && c <= 'f') || (c >= 'A' && c <= 'F')
}

@(private = "file")
fail :: proc(t: ^testing.T, format: string, args: ..any, loc := #caller_location) {
	testing.expectf(t, false, format, ..args, loc = loc)
}
