package topLevel

// GENERATED from ./obj_dir/VtopLevel.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

foreign import VtopLevel_lib {"system:c++", "../../../../obj_dir/VtopLevel.binding.a", "../../../../obj_dir/libVtopLevel.a"}

VtopLevel :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VtopLevel_Ports :: struct {
	clk:           ^u8, // input [0:0]
	force_reset_n: ^u8, // input [0:0]
	nmi_n:         ^u8, // input [0:0]
	irq_n:         ^u8, // input [0:0]
	rdy:           ^u8, // input [0:0]
	mem_rdata:     ^u8, // input [7:0]
	mem_rw:        ^u8, // output [0:0]
	mem_wdata:     ^u8, // output [7:0]
	mem_address:   ^u16, // output [15:0]
	dbg_IR_out:    ^u8, // output [7:0]
	dbg_A_out:     ^u8, // output [7:0]
	dbg_X_out:     ^u8, // output [7:0]
	dbg_Y_out:     ^u8, // output [7:0]
	dbg_S_out:     ^u8, // output [7:0]
	dbg_P_out:     ^u8, // output [7:0]
	dbg_D_out:     ^u16, // output [15:0]
	dbg_T_out:     ^u16, // output [15:0]
	dbg_PC_out:    ^u16, // output [15:0]
	dbg_state_out: ^u16, // output [11:0]
	dbg_sync:      ^u8, // output [0:0]
	dbg_interrupt: ^u8, // output [0:0]
	dbg_jammed:    ^u8, // output [0:0]
}

@(default_calling_convention = "c", link_prefix = "VtopLevel_")
foreign VtopLevel_lib {
	create :: proc() -> VtopLevel ---
	destroy :: proc(instance: VtopLevel) ---
	eval :: proc(instance: VtopLevel) ---
	trace :: proc(instance: VtopLevel, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: VtopLevel) -> VtopLevel_Ports ---
}
