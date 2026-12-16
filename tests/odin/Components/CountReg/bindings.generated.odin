package CountReg

// GENERATED from ./obj_dir/VCountReg.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

// Where the libraries are, relative to this file. Another build of VCountReg can
// be linked instead with -define:VCountReg_LIB_DIR=<folder>.
VCountReg_LIB_DIR :: #config(VCountReg_LIB_DIR, "../../../../obj_dir")

foreign import VCountReg_lib {"system:c++", VCountReg_LIB_DIR + "/VCountReg.binding.a", VCountReg_LIB_DIR + "/libVCountReg.a"}

VCountReg :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VCountReg_Ports :: struct {
	clk:     ^u8, // input [0:0]
	load_h:  ^u8, // input [0:0]
	load_l:  ^u8, // input [0:0]
	l_inc:   ^u8, // input [0:0]
	h_inc:   ^u8, // input [0:0]
	h_dec:   ^u8, // input [0:0]
	reg_in:  ^u16, // input [15:0]
	h_rst_n: ^u8, // input [0:0]
	reg_out: ^u16, // output [15:0]
}

@(default_calling_convention = "c", link_prefix = "VCountReg_")
foreign VCountReg_lib {
	create :: proc() -> VCountReg ---
	destroy :: proc(instance: VCountReg) ---
	eval :: proc(instance: VCountReg) ---
	trace :: proc(instance: VCountReg, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: VCountReg) -> VCountReg_Ports ---
}
