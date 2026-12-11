package topLevel

import "../../LibVerilator/VerilatedVcdC"
import "../../Lib6502/PcState"
import "../../TestMap"
import "core:testing"

foreign import MytopLevel {"../../../../obj_dir/VtopLevel.binding.a", "../../../../obj_dir/libVtopLevel.a"}

VtopLevel :: distinct rawptr

@(default_calling_convention = "c")
foreign MytopLevel {
	@(link_name = "VtopLevel_create")
	create :: proc() -> VtopLevel ---
	@(link_name = "VtopLevel_eval")
	eval :: proc(instance: VtopLevel) ---
	@(link_name = "VtopLevel_destroy")
	destroy :: proc(instance: VtopLevel) ---
	@(link_name = "VtopLevel_trace")
	trace :: proc(instance: VtopLevel, vcdFile: VerilatedVcdC.ptr, levels: i32) ---

	@(link_name = "VtopLevel_get_clk")
	get_clk :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_set_clk")
	set_clk :: proc(instance: VtopLevel, value: u8) ---
	@(link_name = "VtopLevel_set_forceReset_n")
	set_forceReset_n :: proc(instance: VtopLevel, value: u8) ---
	@(link_name = "VtopLevel_set_mem_rData")
	set_mem_rData :: proc(instance: VtopLevel, value: u8) ---
	@(link_name = "VtopLevel_get_mem_rW")
	get_mem_rW :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_mem_wData")
	get_mem_wData :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_IR_out")
	get_dbg_IR_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_A_out")
	get_dbg_A_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_X_out")
	get_dbg_X_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_Y_out")
	get_dbg_Y_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_S_out")
	get_dbg_S_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_dbg_P_out")
	get_dbg_P_out :: proc(instance: VtopLevel) -> u8 ---
	@(link_name = "VtopLevel_get_mem_address")
	get_mem_address :: proc(instance: VtopLevel) -> u16 ---
	@(link_name = "VtopLevel_get_dbg_D_out")
	get_dbg_D_out :: proc(instance: VtopLevel) -> u16 ---
	@(link_name = "VtopLevel_get_dbg_T_out")
	get_dbg_T_out :: proc(instance: VtopLevel) -> u16 ---
	@(link_name = "VtopLevel_get_dbg_PC_out")
	get_dbg_PC_out :: proc(instance: VtopLevel) -> u16 ---
	@(link_name = "VtopLevel_get_dbg_state_out")
	get_dbg_state_out :: proc(instance: VtopLevel) -> u16 ---
	@(link_name = "VtopLevel_get_dbg_sync")
	get_dbg_sync :: proc(instance: VtopLevel) -> u8 ---
}

@(private)
StandardProgramRomAddr :: 0x8000

@(private = "file")
// Update the memory bus (should be called every cycle)
updateMemory :: proc(module: VtopLevel, testMap: TestMap.TestMap) {
	mem_address := get_mem_address(module)
	if get_mem_rW(module) == 1 {
		mem_value := TestMap.readMap(testMap, mem_address)
		set_mem_rData(module, mem_value)
	} else {
		TestMap.writeToMap(testMap, mem_address, get_mem_wData(module))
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
	updateMemory(module, testMap)
	set_clk(module, 1 - get_clk(module))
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
// result of the instruction.
// Returns clock time after done
reset :: proc(
	t: ^testing.T,
	top: VtopLevel,
	testMap: TestMap.TestMap,
	vcdOut: VerilatedVcdC.ptr,
	dumpDuringReset: bool,
) -> int {
	set_forceReset_n(top, 1)
	set_clk(top, 0)
	eval(top)
	counter := 0
	if dumpDuringReset {
		VerilatedVcdC.VerilatedVcd_dump(vcdOut, counter)
	}
	counter += 1

	testing.expect_value(t, get_dbg_PC_out(top), 0x0000)
	testing.expect_value(t, get_dbg_A_out(top), 0)
	testing.expect_value(t, get_dbg_X_out(top), 0)
	testing.expect_value(t, get_dbg_Y_out(top), 0)
	testing.expect_value(t, get_dbg_S_out(top), 0)
	// testing.expect_value(t, get_dbg_P_out(top), 0)
	testing.expect_value(t, get_dbg_state_out(top), 0xf00)

	set_forceReset_n(top, 0)
	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, get_dbg_state_out(top), PcState.boot_1)
	testing.expect_value(t, get_dbg_PC_out(top), 0xfffc)

	set_forceReset_n(top, 1)
	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, get_dbg_state_out(top), PcState.boot_2)
	testing.expect_value(t, get_dbg_PC_out(top), 0xfffd)

	cycle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, get_dbg_state_out(top), PcState.boot_3)
	testing.expect_value(t, get_dbg_PC_out(top), StandardProgramRomAddr)

	toggle_clock(top, testMap, vcdOut, &counter, dumpDuringReset)
	testing.expect_value(t, get_dbg_state_out(top), PcState.fetch)
	testing.expect_value(t, get_dbg_PC_out(top), StandardProgramRomAddr)

	return counter
}
