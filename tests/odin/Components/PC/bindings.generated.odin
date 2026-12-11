package PC

// GENERATED from ./obj_dir/VPC.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

foreign import VPC_lib {"system:c++", "../../../../obj_dir/VPC.binding.a", "../../../../obj_dir/libVPC.a"}

VPC :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VPC_Ports :: struct {
	clk:       ^u8, // input [0:0]
	load_pc_h: ^u8, // input [0:0]
	load_pc_l: ^u8, // input [0:0]
	L_inc:     ^u8, // input [0:0]
	H_inc:     ^u8, // input [0:0]
	H_dec:     ^u8, // input [0:0]
	PC_in:     ^u16, // input [15:0]
	reset_n:   ^u8, // input [0:0]
	PC_out:    ^u16, // output [15:0]
}

@(default_calling_convention = "c", link_prefix = "VPC_")
foreign VPC_lib {
	create :: proc() -> VPC ---
	destroy :: proc(instance: VPC) ---
	eval :: proc(instance: VPC) ---
	trace :: proc(instance: VPC, vcd: VerilatedVcdC.ptr, levels: i32) ---
	ports :: proc(instance: VPC) -> VPC_Ports ---
}
