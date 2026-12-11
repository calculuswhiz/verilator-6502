package ALU

// GENERATED from ./obj_dir/VALU.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

foreign import VALU_lib {"system:c++", "../../../../obj_dir/VALU.binding.a", "../../../../obj_dir/libVALU.a"}

VALU :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VALU_Ports :: struct {
	a:         ^u8, // input [7:0]
	b:         ^u8, // input [7:0]
	b_invert:  ^u8, // input [0:0]
	carryIn:   ^u8, // input [0:0]
	operation: ^u8, // input [3:0]
	negative:  ^u8, // output [0:0]
	overflow:  ^u8, // output [0:0]
	zero:      ^u8, // output [0:0]
	carry:     ^u8, // output [0:0]
	f:         ^u8, // output [7:0]
}

@(default_calling_convention = "c", link_prefix = "VALU_")
foreign VALU_lib {
	create :: proc() -> VALU ---
	destroy :: proc(instance: VALU) ---
	eval :: proc(instance: VALU) ---
	trace :: proc(instance: VALU, vcd: VerilatedVcdC.ptr, levels: i32) ---
	ports :: proc(instance: VALU) -> VALU_Ports ---
}
