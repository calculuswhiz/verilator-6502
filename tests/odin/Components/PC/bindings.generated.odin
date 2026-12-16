package PC

// GENERATED from ./obj_dir/VPC.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

// Where the libraries are, relative to this file. Another build of VPC can
// be linked instead with -define:VPC_LIB_DIR=<folder>.
VPC_LIB_DIR :: #config(VPC_LIB_DIR, "../../../../obj_dir")

foreign import VPC_lib {"system:c++", VPC_LIB_DIR + "/VPC.binding.a", VPC_LIB_DIR + "/libVPC.a"}

VPC :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
VPC_Ports :: struct {
	clk:       ^u8, // input [0:0]
	load_PC_h: ^u8, // input [0:0]
	load_PC_l: ^u8, // input [0:0]
	l_inc:     ^u8, // input [0:0]
	h_inc:     ^u8, // input [0:0]
	h_dec:     ^u8, // input [0:0]
	PC_in:     ^u16, // input [15:0]
	reset_n:   ^u8, // input [0:0]
	PC_out:    ^u16, // output [15:0]
}

@(default_calling_convention = "c", link_prefix = "VPC_")
foreign VPC_lib {
	create :: proc() -> VPC ---
	destroy :: proc(instance: VPC) ---
	eval :: proc(instance: VPC) ---
	trace :: proc(instance: VPC, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: VPC) -> VPC_Ports ---
}
