package topLevel

import "../../LibVerilator/VerilatedVcdC"
import "../../Lib6502/PcState"
import "../../TestMap"
import "core:testing"

@(private)
StandardProgramRomAddr :: 0x8000

// Does the one memory access of the current cycle
@(private = "file")
updateMemory :: proc(module: VtopLevel, testMap: TestMap.TestMap) {
	p := ports(module)
	mem_address := p.mem_address^
	if p.mem_rW^ == 1 {
		mem_value := TestMap.readMap(testMap, mem_address)
		// The CPU is stalled and must ignore what it reads: on the NES, DMA has
		// the bus. This is KIL, which would jam it.
		if p.rdy^ == 0 do mem_value = 0x02
		p.mem_rData^ = mem_value
	} else {
		TestMap.writeToMap(testMap, mem_address, p.mem_wData^)
	}
}

@(private = "file")
toggle_clock :: proc(
	module: VtopLevel,
	testMap: TestMap.TestMap,
	dumpFile: VerilatedVcdC.ptr,
	count: ^int,
	shouldDump: bool,
) {
	p := ports(module)
	// A cycle starts with clk rising, and its bus outputs then hold until the
	// next one. Access memory once per cycle, as a device with side effects
	// would need, and before clk falls, when the CPU decodes what it read.
	if p.clk^ == 1 do updateMemory(module, testMap)
	p.clk^ = 1 - p.clk^
	eval(module)
	if shouldDump {
		VerilatedVcdC.VerilatedVcd_dump(dumpFile, count^)
		count^ += 1
	}
}

@(private = "file")
cycle_clock :: proc(
	module: VtopLevel,
	testMap: TestMap.TestMap,
	dumpFile: VerilatedVcdC.ptr,
	count: ^int,
	shouldDump: bool,
) {
	toggle_clock(module, testMap, dumpFile, count, shouldDump)
	toggle_clock(module, testMap, dumpFile, count, shouldDump)
}

@(private)
run_n_cycles :: proc(
	n: int,
	module: VtopLevel,
	testMap: TestMap.TestMap,
	dumpFile: VerilatedVcdC.ptr,
	count: ^int,
	shouldDump: bool,
) {
	for i in 0 ..< n {
		toggle_clock(module, testMap, dumpFile, count, shouldDump)
		toggle_clock(module, testMap, dumpFile, count, shouldDump)
	}
}

// Drive the reset signals for the tests. Ends on a half-cycle so we can see the
// result of the instruction. startAddress is what the reset vector holds.
// Returns clock time after done
reset :: proc(
	t: ^testing.T,
	top: VtopLevel,
	testMap: TestMap.TestMap,
	vcdOut: VerilatedVcdC.ptr,
	dumpDuringReset: bool,
	startAddress: u16 = StandardProgramRomAddr,
) -> int {
	p := ports(top)
	p.forceReset_n^ = 1
	p.nmi_n^ = 1
	p.irq_n^ = 1
	p.rdy^ = 1
	p.clk^ = 0
	eval(top)
	counter := 0
	if dumpDuringReset {
		VerilatedVcdC.VerilatedVcd_dump(vcdOut, counter)
	}
	counter += 1

	testing.expect_value(t, p.dbg_PC_out^, 0x0000)
	testing.expect_value(t, p.dbg_A_out^, 0)
	testing.expect_value(t, p.dbg_X_out^, 0)
	testing.expect_value(t, p.dbg_Y_out^, 0)
	testing.expect_value(t, p.dbg_S_out^, 0)
	testing.expect_value(t, p.dbg_state_out^, 0xf00)

	p.forceReset_n^ = 0
	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, p.dbg_state_out^, PcState.boot_1)
	testing.expect_value(t, p.dbg_PC_out^, 0xfffc)

	p.forceReset_n^ = 1
	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, p.dbg_state_out^, PcState.boot_2)
	testing.expect_value(t, p.dbg_PC_out^, 0xfffd)

	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, p.dbg_state_out^, PcState.boot_3)
	testing.expect_value(t, p.dbg_PC_out^, startAddress)

	toggle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, p.dbg_state_out^, PcState.fetch)
	testing.expect_value(t, p.dbg_PC_out^, startAddress)
	// Reset takes 3 off S and sets I
	testing.expect_value(t, p.dbg_S_out^, 0xfd)
	testing.expect_value(t, p.dbg_P_out^, 0x24)

	return counter
}
