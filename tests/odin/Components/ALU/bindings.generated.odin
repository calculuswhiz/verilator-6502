package ALU

// GENERATED from ./obj_dir/VALU.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

// Where the libraries are, relative to this file. Another build of VALU can
// be linked instead with -define:VALU_LIB_DIR=<folder>.
VALU_LIB_DIR :: #config(VALU_LIB_DIR, "../../../../obj_dir")

foreign import VALU_lib {"system:c++", VALU_LIB_DIR + "/VALU.binding.a", VALU_LIB_DIR + "/libVALU.a"}

VALU :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VALU_Ports :: struct {
	a:         ^u8, // input [7:0]
	b:         ^u8, // input [7:0]
	b_invert:  ^u8, // input [0:0]
	carry_in:  ^u8, // input [0:0]
	operation: ^u8, // input [3:0]
	flags:     ^u8, // output [3:0]
	f:         ^u8, // output [7:0]
}

@(default_calling_convention = "c", link_prefix = "VALU_")
foreign VALU_lib {
	create :: proc() -> VALU ---
	destroy :: proc(instance: VALU) ---
	eval :: proc(instance: VALU) ---
	trace :: proc(instance: VALU, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: VALU) -> VALU_Ports ---
}
