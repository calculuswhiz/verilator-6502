package cpu_6502

import "../../LibVerilator/VerilatedVcdC"
import "../../Lib6502/PcState"
import "../../TestMap"
import "core:testing"

@(private)
STANDARD_PROGRAM_ROM_ADDR :: 0x8000

// Does the one memory access of the current cycle
@(private = "file")
update_memory :: proc(module: Vcpu_6502, test_map: TestMap.Test_Map) {
	p := ports(module)
	mem_address := p.mem_address^
	if p.mem_rw^ == 1 {
		mem_value := TestMap.read_map(test_map, mem_address)
		// The CPU is stalled and must ignore what it reads: on the NES, DMA has
		// the bus. This is KIL, which would jam it.
		if p.rdy^ == 0 do mem_value = 0x02
		p.mem_rdata^ = mem_value
	} else {
		TestMap.write_to_map(test_map, mem_address, p.mem_wdata^)
	}
}

@(private = "file")
toggle_clock :: proc(
	module: Vcpu_6502,
	test_map: TestMap.Test_Map,
	dump_file: VerilatedVcdC.Ptr,
	count: ^int,
	should_dump: bool,
) {
	p := ports(module)
	// A cycle starts with clk rising, and its bus outputs then hold until the
	// next one. Access memory once per cycle, as a device with side effects
	// would need, and before clk falls, when the CPU decodes what it read.
	if p.clk^ == 1 do update_memory(module, test_map)
	p.clk^ = 1 - p.clk^
	eval(module)
	if should_dump {
		VerilatedVcdC.VerilatedVcd_dump(dump_file, count^)
		count^ += 1
	}
}

@(private = "file")
cycle_clock :: proc(
	module: Vcpu_6502,
	test_map: TestMap.Test_Map,
	dump_file: VerilatedVcdC.Ptr,
	count: ^int,
	should_dump: bool,
) {
	toggle_clock(module, test_map, dump_file, count, should_dump)
	toggle_clock(module, test_map, dump_file, count, should_dump)
}

@(private)
run_n_cycles :: proc(
	n: int,
	module: Vcpu_6502,
	test_map: TestMap.Test_Map,
	dump_file: VerilatedVcdC.Ptr,
	count: ^int,
	should_dump: bool,
) {
	for i in 0 ..< n {
		toggle_clock(module, test_map, dump_file, count, should_dump)
		toggle_clock(module, test_map, dump_file, count, should_dump)
	}
}

// Drive the reset signals for the tests. Ends on a half-cycle so we can see the
// result of the instruction. start_address is what the reset vector holds.
// Returns clock time after done
reset :: proc(
	t: ^testing.T,
	top: Vcpu_6502,
	test_map: TestMap.Test_Map,
	vcd_out: VerilatedVcdC.Ptr,
	dump_during_reset: bool,
	start_address: u16 = STANDARD_PROGRAM_ROM_ADDR,
) -> int {
	p := ports(top)
	p.force_reset_n^ = 1
	p.nmi_n^ = 1
	p.irq_n^ = 1
	p.rdy^ = 1
	p.clk^ = 0
	eval(top)
	counter := 0
	if dump_during_reset {
		VerilatedVcdC.VerilatedVcd_dump(vcd_out, counter)
	}
	counter += 1

	testing.expect_value(t, p.dbg_PC_out^, 0x0000)
	testing.expect_value(t, p.dbg_A_out^, 0)
	testing.expect_value(t, p.dbg_X_out^, 0)
	testing.expect_value(t, p.dbg_Y_out^, 0)
	testing.expect_value(t, p.dbg_S_out^, 0)
	testing.expect_value(t, p.dbg_state_out^, 0xf00)

	p.force_reset_n^ = 0
	cycle_clock(top, test_map, vcd_out, &counter, dump_during_reset)
	testing.expect_value(t, p.dbg_state_out^, PcState.BOOT_1)
	testing.expect_value(t, p.dbg_PC_out^, 0xfffc)

	p.force_reset_n^ = 1
	cycle_clock(top, test_map, vcd_out, &counter, dump_during_reset)
	testing.expect_value(t, p.dbg_state_out^, PcState.BOOT_2)
	testing.expect_value(t, p.dbg_PC_out^, 0xfffd)

	cycle_clock(top, test_map, vcd_out, &counter, dump_during_reset)
	testing.expect_value(t, p.dbg_state_out^, PcState.BOOT_3)
	testing.expect_value(t, p.dbg_PC_out^, start_address)

	toggle_clock(top, test_map, vcd_out, &counter, dump_during_reset)
	testing.expect_value(t, p.dbg_state_out^, PcState.FETCH)
	testing.expect_value(t, p.dbg_PC_out^, start_address)
	// Reset takes 3 off S and sets I
	testing.expect_value(t, p.dbg_S_out^, 0xfd)
	testing.expect_value(t, p.dbg_P_out^, 0x24)

	return counter
}
