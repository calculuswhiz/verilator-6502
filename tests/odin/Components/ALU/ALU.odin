package ALU

// [ALU.sv](../../../../verilog/ALU.sv)

import "../../LibVerilator/VerilatedContext"
import "core:testing"

Alu_Op :: enum {
	alu_adc = 0x0,
	alu_eor = 0x1,
	alu_ora = 0x2,
	alu_and = 0x3,
	alu_ror = 0x4,
	alu_alr = 0x5,
	alu_arr = 0x6,
	alu_pas = 0xf,
}

// create/destroy/eval/ports come from bindings.generated.odin (built by make).
// Tests drive inputs and read outputs through the port pointers: p.a^ = ..., p.f^.

// The ALU's flags output, alu_flags_t in cpu_pkg: {V, C, N, Z} with V the
// high bit. A bit_field lists its fields from the low bit up.
Alu_Flags :: bit_field u8 {
	Z: u8 | 1,
	N: u8 | 1,
	C: u8 | 1,
	V: u8 | 1,
}

flags :: proc(p: VALU_Ports) -> Alu_Flags {
	return transmute(Alu_Flags)p.flags^
}

@(test)
test_adc :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_adc)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x1f, 0x01, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x20)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 0)

	p.a^, p.b^ = 0x7f, 0x01
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x80)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 1)

	p.a^, p.b^ = 0xff, 0x01
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 0)

	p.a^, p.b^ = 0xff, 0x80
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x7f)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 1)

	p.a^, p.b^, p.carry_in^ = 0x00, 0x00, 1
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x01)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 0)
}

// NOTE: sbc consolidated with adc
@(test)
test_sbc :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_adc)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x00, 0x01, 1, 1
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0xff)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 0)

	p.a^, p.b^ = 0x80, 0x01
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x7f)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 1)

	p.a^, p.b^ = 0x7f, 0xff
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x80)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 1)

	p.a^, p.b^, p.carry_in^ = 0xc0, 0x40, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x7f)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 1)
}

@(test)
test_eor :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_eor)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0xaa, 0xaa, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)

	p.a^, p.b^ = 0xff, 0xaa
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x55)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
}

@(test)
test_ora :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_ora)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0xaa, 0x55, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0xff)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)

	p.a^, p.b^ = 0x00, 0x00
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
}

@(test)
test_and :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_and)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0xaa, 0x55, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)

	p.a^, p.b^ = 0xff, 0x55
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x55)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
}

@(test)
test_ror :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_ror)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x00, 0x01, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 1)

	p.a^, p.b^ = 0x00, 0x02
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x01)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)

	p.a^, p.b^ = 0x00, 0x03
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x01)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)

	p.a^, p.b^, p.carry_in^ = 0x00, 0x00, 1
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x80)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
}

@(test)
test_rol :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_adc)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x80, 0x80, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 1)

	p.a^, p.b^ = 0x40, 0x40
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x80)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)

	p.a^, p.b^ = 0xc0, 0xc0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x80)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)

	p.a^, p.b^, p.carry_in^ = 0x00, 0x00, 1
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x01)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)

}

@(test)
test_lsr :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_ror)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x00, 0x01, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 1)

	p.a^, p.b^ = 0x00, 0x02
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x01)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)
}

@(test)
test_alr :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_alr)

	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0x00, 0x00, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 0)

	p.a^, p.b^ = 0xff, 0b1010_1010
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0b0101_0101)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 0)

	p.a^, p.b^ = 0xff, 0b0101_0101
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0b0010_1010)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
}

// (a AND b) ROR, C from bit 6 and V from bit 6 XOR bit 5 of the result
@(test)
test_arr :: proc(t: ^testing.T) {
	verilator_context := VerilatedContext.create()
	defer VerilatedContext.destroy(verilator_context)

	alu_inst := create()
	defer destroy(alu_inst)
	p := ports(alu_inst)

	p.operation^ = u8(Alu_Op.alu_arr)

	// Bits 6 and 5 both set: C, no V
	p.a^, p.b^, p.carry_in^, p.b_invert^ = 0xff, 0xc0, 0, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x60)
	testing.expect_value(t, flags(p).N, 0)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 0)

	// Only bit 6: C and V. Carry in becomes bit 7
	p.a^, p.b^, p.carry_in^ = 0xff, 0x80, 1
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0xc0)
	testing.expect_value(t, flags(p).N, 1)
	testing.expect_value(t, flags(p).Z, 0)
	testing.expect_value(t, flags(p).C, 1)
	testing.expect_value(t, flags(p).V, 1)

	// Only bit 5: V, no C
	p.a^, p.b^, p.carry_in^ = 0xff, 0x40, 0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x20)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 1)

	// Neither: no C or V
	p.a^, p.b^ = 0x0f, 0xf0
	eval(alu_inst)
	testing.expect_value(t, p.f^, 0x00)
	testing.expect_value(t, flags(p).Z, 1)
	testing.expect_value(t, flags(p).C, 0)
	testing.expect_value(t, flags(p).V, 0)
}
