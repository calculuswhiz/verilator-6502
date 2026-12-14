package SPReg

import "../../LibVerilator/VerilatedContext"
import "core:testing"

@(private = "file")
cycle_clock :: proc(reg: VSPReg) {
	p := ports(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
	p.clk^ = 1 - p.clk^
	eval(reg)
}

@(test)
test_SPReg :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	reg: VSPReg = create()
	defer destroy(reg)

	p := ports(reg)

	p.clk^ = 0
	p.load^ = 0
	p.inc^ = 0
	p.dec^ = 0
	p.in_^ = 0
	eval(reg)
	testing.expect_value(t, p.out^, 0)

	p.in_^ = 42
	cycle_clock(reg)
	testing.expect_value(t, p.out^, 0)
	p.load^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.out^, 42)
	p.load^ = 0

	p.inc^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.out^, 43)
	p.inc^ = 0

	p.dec^ = 1
	cycle_clock(reg)
	testing.expect_value(t, p.out^, 42)
	p.dec^ = 0
}
