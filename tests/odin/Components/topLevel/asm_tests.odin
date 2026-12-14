package topLevel

// Each test runs `6502-code/ROM/<name>.test.asm` and checks its `; expect`
// comments. See asm_runner.odin for the syntax.

import "core:testing"

@(test)
asm_load_store :: proc(t: ^testing.T) {run_asm_test(t, "load_store")}

@(test)
asm_stack :: proc(t: ^testing.T) {run_asm_test(t, "stack")}

@(test)
asm_reset :: proc(t: ^testing.T) {run_asm_test(t, "reset")}

@(test)
asm_jmp :: proc(t: ^testing.T) {run_asm_test(t, "jmp")}

@(test)
asm_subroutines :: proc(t: ^testing.T) {run_asm_test(t, "subroutines")}

@(test)
asm_transfer :: proc(t: ^testing.T) {run_asm_test(t, "transfer")}

@(test)
asm_inc_dec_x_y :: proc(t: ^testing.T) {run_asm_test(t, "inc_dec_x_y")}

@(test)
asm_brk_rti :: proc(t: ^testing.T) {run_asm_test(t, "brk_rti")}

@(test)
asm_interrupts :: proc(t: ^testing.T) {run_asm_test(t, "interrupts")}

@(test)
asm_irq_held :: proc(t: ^testing.T) {run_asm_test(t, "irq_held")}

@(test)
asm_nmi_late :: proc(t: ^testing.T) {run_asm_test(t, "nmi_late")}

@(test)
asm_rdy :: proc(t: ^testing.T) {run_asm_test(t, "rdy")}

@(test)
asm_flags_branch :: proc(t: ^testing.T) {run_asm_test(t, "flags_branch")}

@(test)
asm_arithmetic :: proc(t: ^testing.T) {run_asm_test(t, "arithmetic")}

@(test)
asm_arithmetic_indirect :: proc(t: ^testing.T) {run_asm_test(t, "arithmetic_indirect")}

@(test)
asm_shift :: proc(t: ^testing.T) {run_asm_test(t, "shift")}

@(test)
asm_bitwise :: proc(t: ^testing.T) {run_asm_test(t, "bitwise")}

@(test)
asm_compare :: proc(t: ^testing.T) {run_asm_test(t, "compare")}

@(test)
asm_indexed :: proc(t: ^testing.T) {run_asm_test(t, "indexed")}

@(test)
asm_page_cross :: proc(t: ^testing.T) {run_asm_test(t, "page_cross")}

@(test)
asm_bit_decimal :: proc(t: ^testing.T) {run_asm_test(t, "bit_decimal")}

@(test)
asm_unofficial_imm :: proc(t: ^testing.T) {run_asm_test(t, "unofficial_imm")}

@(test)
asm_unofficial_rmw :: proc(t: ^testing.T) {run_asm_test(t, "unofficial_rmw")}

@(test)
asm_unofficial_lax_sax :: proc(t: ^testing.T) {run_asm_test(t, "unofficial_lax_sax")}

@(test)
asm_unofficial_nop :: proc(t: ^testing.T) {run_asm_test(t, "unofficial_nop")}
