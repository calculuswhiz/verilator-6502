package CountReg

// GENERATED from ./obj_dir/VCountReg.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

foreign import VCountReg_lib {"system:c++", "../../../../obj_dir/VCountReg.binding.a", "../../../../obj_dir/libVCountReg.a"}

VCountReg :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VCountReg_Ports :: struct {
	clk:     ^u8, // input [0:0]
	load_h:  ^u8, // input [0:0]
	load_l:  ^u8, // input [0:0]
	L_inc:   ^u8, // input [0:0]
	H_inc:   ^u8, // input [0:0]
	H_dec:   ^u8, // input [0:0]
	reg_in:  ^u16, // input [15:0]
	H_rst_n: ^u8, // input [0:0]
	reg_out: ^u16, // output [15:0]
}

@(default_calling_convention = "c", link_prefix = "VCountReg_")
foreign VCountReg_lib {
	create :: proc() -> VCountReg ---
	destroy :: proc(instance: VCountReg) ---
	eval :: proc(instance: VCountReg) ---
	trace :: proc(instance: VCountReg, vcd: VerilatedVcdC.ptr, levels: i32) ---
	ports :: proc(instance: VCountReg) -> VCountReg_Ports ---
}
