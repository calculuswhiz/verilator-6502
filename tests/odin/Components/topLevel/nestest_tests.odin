package topLevel

/*
Runs Kevin Horton's nestest ROM and compares the CPU with the log of a known
good emulator (Nintendulator) before every instruction: PC, the instruction's
bytes, A, X, Y, P, S, and the cycle count so far.

`make nestest` downloads the ROM and the log and runs this. The ROM isn't ours,
so it isn't in the repo, and this test is skipped until it has been downloaded.

The ROM starts at $C000 here instead of at its reset vector. That runs every
test without a PPU or a controller, and is what the log did.
*/

import "../../LibVerilator/VerilatedContext"
import "../../TestMap"
import "core:fmt"
import "core:log"
import "core:os"
import "core:strconv"
import "core:strings"
import "core:testing"

@(private = "file")
ROM_PATH :: "./obj_dir/nestest.nes"
@(private = "file")
LOG_PATH :: "./obj_dir/nestest.log"
@(private = "file")
AUTOMATION_START :: 0xc000
// iNES file: a 16 byte header, then 16K of program, then graphics
@(private = "file")
HEADER_SIZE :: 0x10
@(private = "file")
PRG_SIZE :: 0x4000
// The log counts the 7 cycles of the 6502's reset
@(private = "file")
RESET_CYCLES :: 7
@(private = "file")
MAX_INSTRUCTION_CYCLES :: 16

@(private = "file")
Cpu_State :: struct {
	pc:            u16,
	a, x, y, p, s: u8,
	cycle:         int,
}

@(test)
nestest :: proc(t: ^testing.T) {
	if !os.exists(ROM_PATH) || !os.exists(LOG_PATH) {
		log.warn("nestest SKIPPED: run `make nestest` to download it")
		return
	}
	rom, rom_err := os.read_entire_file(ROM_PATH, context.allocator)
	defer delete(rom)
	reference, log_err := os.read_entire_file(LOG_PATH, context.allocator)
	defer delete(reference)
	if rom_err != nil || log_err != nil || len(rom) < HEADER_SIZE + PRG_SIZE {
		testing.expectf(t, false, "can't read nestest: %v, %v", rom_err, log_err)
		return
	}

	memory: [0x1_0000]u8
	prg := rom[HEADER_SIZE:][:PRG_SIZE]
	// The NES shows a 16K program twice
	copy(memory[0x8000:], prg)
	copy(memory[0xc000:], prg)
	memory[0xfffc] = AUTOMATION_START & 0xff
	memory[0xfffd] = AUTOMATION_START >> 8
	test_map := TestMap.init_map(&memory, 0x8000)

	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)
	top := create()
	defer destroy(top)
	p := ports(top)
	counter := reset(t, top, test_map, nil, false, AUTOMATION_START)

	cycle := RESET_CYCLES
	lines := 0
	matched := 0
	previous := "(reset)"
	text := string(reference)
	for line in strings.split_lines_iterator(&text) {
		if line == "" do continue
		lines += 1

		expected, ok := parse_line(line)
		if !ok {
			testing.expectf(t, false, "%s:%d: can't parse `%s`", LOG_PATH, lines, line)
			return
		}
		got := Cpu_State {
			pc    = p.dbg_PC_out^,
			a     = p.dbg_A_out^,
			x     = p.dbg_X_out^,
			y     = p.dbg_Y_out^,
			p     = p.dbg_P_out^,
			s     = p.dbg_S_out^,
			cycle = cycle,
		}
		// Everything after the first difference would be wrong too, so stop
		if got != expected {
			testing.expectf(
				t,
				false,
				"%s:%d: wrong after `%s`\n  expected %s\n  got      %s",
				LOG_PATH,
				lines,
				previous,
				describe(expected),
				describe(got),
			)
			return
		}
		if !same_bytes(line, memory[:], got.pc) {
			testing.expectf(t, false, "%s:%d: $%04x doesn't hold `%s`", LOG_PATH, lines, got.pc, line[6:14])
			return
		}

		matched = cycle
		previous = strings.trim_space(line[:48])
		for i := 1; ; i += 1 {
			run_n_cycles(1, top, test_map, nil, &counter, false)
			cycle += 1
			if p.dbg_sync^ == 1 do break
			if i >= MAX_INSTRUCTION_CYCLES {
				testing.expectf(t, false, "%s:%d: `%s` never finished", LOG_PATH, lines, previous)
				return
			}
		}
	}

	testing.expectf(t, lines > 0, "%s is empty", LOG_PATH)
	// The ROM's own verdict: the number of the last official and unofficial test
	// that failed. nestest.txt lists them.
	testing.expectf(t, memory[2] == 0, "nestest reports error $%02x (official opcodes)", memory[2])
	testing.expectf(t, memory[3] == 0, "nestest reports error $%02x (unofficial opcodes)", memory[3])
	log.infof("nestest: matches the log at all %d instructions, up to cycle %d", lines, matched)
}

@(private = "file")
describe :: proc(state: Cpu_State) -> string {
	return fmt.tprintf(
		"PC=$%04x A=$%02x X=$%02x Y=$%02x P=$%02x S=$%02x cycle=%d",
		state.pc,
		state.a,
		state.x,
		state.y,
		state.p,
		state.s,
		state.cycle,
	)
}

// Log lines have fixed columns up to the PPU's position:
// C000  4C F5 C5  JMP $C5F5                       A:00 X:00 Y:00 P:24 SP:FD PPU:  0, 21 CYC:7
@(private = "file")
parse_line :: proc(line: string) -> (state: Cpu_State, ok: bool) {
	if len(line) < 73 do return
	state.pc = u16(strconv.parse_u64_of_base(line[:4], 16) or_return)

	hex_after :: proc(line, name: string) -> (value: u8, ok: bool) {
		at := strings.index(line[48:], name)
		if at < 0 do return
		digits := line[48 + at + len(name):]
		if len(digits) < 2 do return
		return u8(strconv.parse_u64_of_base(digits[:2], 16) or_return), true
	}
	state.a = hex_after(line, "A:") or_return
	state.x = hex_after(line, "X:") or_return
	state.y = hex_after(line, "Y:") or_return
	state.p = hex_after(line, " P:") or_return
	state.s = hex_after(line, "SP:") or_return

	at := strings.index(line, "CYC:")
	if at < 0 do return
	state.cycle = strconv.parse_int(strings.trim_space(line[at + len("CYC:"):]), 10) or_return
	return state, true
}

// Whether memory holds the instruction the log says it does
@(private = "file")
same_bytes :: proc(line: string, memory: []u8, pc: u16) -> bool {
	for i in 0 ..< 3 {
		digits := line[6 + 3 * i:][:2]
		if digits == "  " do break
		value, ok := strconv.parse_u64_of_base(digits, 16)
		if !ok || memory[pc + u16(i)] != u8(value) do return false
	}
	return true
}
