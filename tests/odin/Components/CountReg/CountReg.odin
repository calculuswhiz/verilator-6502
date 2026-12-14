package CountReg

import "../../LibVerilator/VerilatedContext"
import "core:testing"

@(private = "file")
cycle_clock :: proc(reg: VCountReg) {
	p := ports(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
}

@(test)
test_CountReg :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	reg := create()
	defer destroy(reg)

	p := ports(reg)

	p.clk^ = 0
	p.load_l^ = 0
	p.l_inc^ = 0
	p.h_inc^ = 0
	p.h_dec^ = 0
	p.h_rst_n^ = 1
	eval(reg)
	testing.expect_value(t, p.reg_out^, 0)

	p.load_l^ = 1
	p.reg_in^ = 0x34
	cycle_clock(reg)
	testing.expect_value(t, p.reg_out^, 0x0034)
	p.load_l^ = 0
	p.reg_in^ = 0

	p.load_h^ = 1
	p.reg_in^ = 0x1200
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1234)
	p.load_h^ = 0

	p.l_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1235)
	p.l_inc^ = 0

	p.h_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1335)
	p.h_inc^ = 0

	p.h_dec^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1235)
	p.h_dec^ = 0

	p.h_rst_n^ = 0
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x0035)

	p.h_rst_n^ = 0
	p.load_l^ = 1
	p.reg_in^ = 0x78
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x0078)
	p.load_l^ = 0
	p.h_rst_n^ = 1

	// Increment L wraps within the page, without carrying into H
	p.reg_in^ = 0x12ff
	p.load_h^ = 1
	p.load_l^ = 1
	cycle_clock(reg)
	p.load_h^ = 0
	p.load_l^ = 0
	p.l_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1200)
	p.l_inc^ = 0
}
