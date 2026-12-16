package SPReg

// GENERATED from ./obj_dir/VSPReg.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

// Where the libraries are, relative to this file. Another build of VSPReg can
// be linked instead with -define:VSPReg_LIB_DIR=<folder>.
VSPReg_LIB_DIR :: #config(VSPReg_LIB_DIR, "../../../../obj_dir")

foreign import VSPReg_lib {"system:c++", VSPReg_LIB_DIR + "/VSPReg.binding.a", VSPReg_LIB_DIR + "/libVSPReg.a"}

VSPReg :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VSPReg_Ports :: struct {
	clk:  ^u8, // input [0:0]
	load: ^u8, // input [0:0]
	inc:  ^u8, // input [0:0]
	dec:  ^u8, // input [0:0]
	in_:  ^u8, // input [7:0]
	out:  ^u8, // output [7:0]
}

@(default_calling_convention = "c", link_prefix = "VSPReg_")
foreign VSPReg_lib {
	create :: proc() -> VSPReg ---
	destroy :: proc(instance: VSPReg) ---
	eval :: proc(instance: VSPReg) ---
	trace :: proc(instance: VSPReg, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: VSPReg) -> VSPReg_Ports ---
}
