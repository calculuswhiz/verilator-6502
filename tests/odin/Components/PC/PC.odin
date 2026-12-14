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
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	reg := create()
	defer destroy(reg)

	p := ports(reg)

	p.clk^ = 0
	p.load_PC_h^ = 0
	p.load_PC_l^ = 0
	p.l_inc^ = 0
	p.h_inc^ = 0
	p.h_dec^ = 0
	p.reset_n^ = 1
	eval(reg)
	testing.expect_value(t, p.PC_out^, 0x0000)

	p.reset_n^ = 0
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xfffc)

	p.reset_n^ = 1
	p.load_PC_l^ = 1
	p.PC_in^ = 0x0034
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xff34)
	p.load_PC_l^ = 0
	p.PC_in^ = 0

	p.load_PC_h^ = 1
	p.PC_in^ = 0x1200
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1234)
	p.load_PC_h^ = 0

	p.l_inc^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1235)
	p.l_inc^ = 0

	p.h_inc^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1335)
	p.h_inc^ = 0

	p.h_dec^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0x1235)
	p.h_dec^ = 0

	p.reset_n^ = 0
	cycle_clock(reg)
	testing.expect_value(t, p.PC_out^, 0xfffc)
}
