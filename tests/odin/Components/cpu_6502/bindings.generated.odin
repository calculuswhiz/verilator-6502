package cpu_6502

// GENERATED from ./obj_dir/Vcpu_6502.h by scripts/generateBindings.odin. DO NOT EDIT.

import "../../LibVerilator/VerilatedVcdC"

// Where the libraries are, relative to this file. Another build of Vcpu_6502 can
// be linked instead with -define:Vcpu_6502_LIB_DIR=<folder>.
Vcpu_6502_LIB_DIR :: #config(Vcpu_6502_LIB_DIR, "../../../../obj_dir")

foreign import Vcpu_6502_lib {"system:c++", Vcpu_6502_LIB_DIR + "/Vcpu_6502.binding.a", Vcpu_6502_LIB_DIR + "/libVcpu_6502.a"}

Vcpu_6502 :: distinct rawptr

// Pointers to every port of the model. Valid until destroy().
Vcpu_6502_Ports :: struct {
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

@(default_calling_convention = "c", link_prefix = "Vcpu_6502_")
foreign Vcpu_6502_lib {
	create :: proc() -> Vcpu_6502 ---
	destroy :: proc(instance: Vcpu_6502) ---
	eval :: proc(instance: Vcpu_6502) ---
	trace :: proc(instance: Vcpu_6502, vcd: VerilatedVcdC.Ptr, levels: i32) ---
	ports :: proc(instance: Vcpu_6502) -> Vcpu_6502_Ports ---
}
