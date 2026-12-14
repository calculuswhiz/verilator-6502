package topLevel

// KIL, and the unstable opcodes that aren't implemented, jam the CPU. A program
// can't carry on from that, so this doesn't use asm_runner.odin.

import "../../LibVerilator/VerilatedContext"
import "../../TestMap"
import "core:testing"

@(private = "file")
CLI :: 0x58
@(private = "file")
NOP :: 0xea

@(private = "file")
JAMS :: []int {
	// KIL
	0x02, 0x12, 0x22, 0x32, 0x42, 0x52, 0x62, 0x72, 0x92, 0xb2, 0xd2, 0xf2,
	// XAA, AHX, TAS, SHY, SHX, AHX, LAS
	0x8b, 0x93, 0x9b, 0x9c, 0x9e, 0x9f, 0xbb,
}

@(test)
test_jam :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	for opcode in 0x00 ..= 0xff {
		should_jam := false
		for jam in JAMS do should_jam |= jam == opcode

		memory: [0x1_0000]u8
		// CLI, so that only the jam can hold off an IRQ
		memory[0x8000] = CLI
		memory[0x8001] = u8(opcode)
		memory[0x8002] = NOP
		// Every vector is $8000
		memory[0xfffb] = 0x80
		memory[0xfffd] = 0x80
		memory[0xffff] = 0x80
		test_map := TestMap.init_map(&memory, STANDARD_PROGRAM_ROM_ADDR)

		top := create()
		defer destroy(top)
		p := ports(top)
		counter := reset(t, top, test_map, nil, false)

		// Up to the opcode's second cycle
		run_n_cycles(3, top, test_map, nil, &counter, false)
		testing.expectf(
			t,
			(p.dbg_jammed^ == 1) == should_jam,
			"$%02x: jammed is %d",
			opcode,
			p.dbg_jammed^,
		)
		if !should_jam do continue

		// Nothing changes, not even for interrupts
		p.irq_n^ = 0
		p.nmi_n^ = 0
		for _ in 0 ..< 50 {
			run_n_cycles(1, top, test_map, nil, &counter, false)
			testing.expect_value(t, p.dbg_jammed^, 1)
			testing.expect_value(t, p.dbg_sync^, 0)
			testing.expect_value(t, p.mem_rw^, 1)
			testing.expect_value(t, p.mem_address^, 0xffff)
			testing.expect_value(t, p.dbg_PC_out^, 0x8002)
			testing.expect_value(t, p.dbg_S_out^, 0xfd)
		}

		// Reset gets it going again, and forgets the NMI
		p.irq_n^ = 1
		p.nmi_n^ = 1
		memory[0x8001] = NOP
		p.force_reset_n^ = 0
		run_n_cycles(1, top, test_map, nil, &counter, false)
		testing.expect_value(t, p.dbg_jammed^, 0)
		p.force_reset_n^ = 1
		run_n_cycles(3, top, test_map, nil, &counter, false)
		testing.expect_value(t, p.dbg_sync^, 1)
		testing.expect_value(t, p.dbg_PC_out^, 0x8000)
		run_n_cycles(4, top, test_map, nil, &counter, false)
		testing.expect_value(t, p.dbg_sync^, 1)
		testing.expect_value(t, p.dbg_interrupt^, 0)
		testing.expect_value(t, p.dbg_PC_out^, 0x8002)
	}
}
