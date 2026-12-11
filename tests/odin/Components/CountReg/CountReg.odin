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
	verilatorContext := VerilatedContext.create()
	defer VerilatedContext.destroy(verilatorContext)

	reg := create()
	defer destroy(reg)

	p := ports(reg)

	p.clk^ = 0
	p.load_l^ = 0
	p.L_inc^ = 0
	p.H_inc^ = 0
	p.H_dec^ = 0
	p.H_rst_n^ = 1
	eval(reg)
	testing.expect_value(t, p.reg_out^, 0)

	// Load L
	p.load_l^ = 1
	p.reg_in^ = 0x34
	cycle_clock(reg)
	testing.expect_value(t, p.reg_out^, 0x0034)
	p.load_l^ = 0
	p.reg_in^ = 0

	// Load H
	p.load_h^ = 1
	p.reg_in^ = 0x1200
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1234)
	p.load_h^ = 0

	// Increment L
	p.L_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1235)
	p.L_inc^ = 0

	// Increment H
	p.H_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1335)
	p.H_inc^ = 0

	// Decrement H
	p.H_dec^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1235)
	p.H_dec^ = 0

	// Reset H
	p.H_rst_n^ = 0
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x0035)

	// Load L with reset
	p.H_rst_n^ = 0
	p.load_l^ = 1
	p.reg_in^ = 0x78
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x0078)
	p.load_l^ = 0
	p.H_rst_n^ = 1

	// Increment L wraps within the page, without carrying into H
	p.reg_in^ = 0x12ff
	p.load_h^ = 1
	p.load_l^ = 1
	cycle_clock(reg)
	p.load_h^ = 0
	p.load_l^ = 0
	p.L_inc^ = 1
	cycle_clock(reg)

	testing.expect_value(t, p.reg_out^, 0x1200)
	p.L_inc^ = 0
}
