package PC

import "../../LibVerilator/VerilatedContext"
import "core:testing"

cycle_clock :: proc(reg: VPC) {
	p := ports(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
}

@(test)
test :: proc(t: ^testing.T) {
	verilatorContext := VerilatedContext.create()
	defer VerilatedContext.destroy(verilatorContext)

	reg := create()
	defer destroy(reg)

	p := ports(reg)

	p.clk^ = 0
	p.load_pc_h^ = 0
	p.load_pc_l^ = 0
	p.L_inc^ = 0
	p.H_inc^ = 0
	p.H_dec^ = 0
	p.reset_n^ = 1
	eval(reg)
	// Note: init value is 0, reset value is 0xfffc
	testing.expect_value(t, p.PC_out^, 0x0000)

	p.reset_n^ = 0
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xfffc)

	// Load L
	p.reset_n^ = 1
	p.load_pc_l^ = 1
	p.PC_in^ = 0x0034
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xff34)
	p.load_pc_l^ = 0
	p.PC_in^ = 0

	// Load H
	p.load_pc_h^ = 1
	p.PC_in^ = 0x1200
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1234)
	p.load_pc_h^ = 0

	// Increment L
	p.L_inc^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1235)
	p.L_inc^ = 0

	// Increment H
	p.H_inc^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1335)
	p.H_inc^ = 0

	// Decrement H
	p.H_dec^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1235)
	p.H_dec^ = 0

	// Reset H
	p.reset_n^ = 0
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xfffc)
}
