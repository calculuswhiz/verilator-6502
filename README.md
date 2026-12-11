# 6502 on verilator

This project is a continuation on the work I did [here](https://github.com/calculuswhiz/xilinx-6502). That project is very outdated and broken, but maybe you can use some of the xilinx stuff for easier setup.

This is a purely digital SystemVerilog simulation. It is not a hardware copy of a 6502. It has different architecture, for example:
- Every CPU is distinct and in theory cannot interfere with others
    - Unofficial opcodes will be implemented with extra dedicated ALU ops

## Requirements

- Verilator
- clang++ **From LLVM**. In particular, don't use the MacOS one.
  - This is being used to generate C bindings for use with languages that support it
- odin. If you don't like Odin, the provided C bindings (built in makefile) should make it easier to bind to whatever language you want that supports C interfacing. However, the tests are written in Odin.
- xa assembler. Builds the asm files into a memory map

## Running tests

This is all you have to do to run all:

    odin test ./tests/odin/TestRunner -all-packages

For a single component, e.g., ALU:

    odin test ./tests/odin/Components/ALU

### CPU tests

Each program in `6502-code/ROM/*.test.asm` states its expected results in its own comments:

    lda #$00          ; expect A=$00 P=Z
    sta $0200         ; expect [$0200]=$00
    bcs target        ; expect PC=target cycles=3

Every instruction's cycle count is also checked against `scripts/6502_opcode_cycles.csv`. Failures point at the source line, e.g. `6502-code/ROM/stack.test.asm:12: `pha`: [$01ff] expected $ff, got $00`. To add a program, write the `.asm` (end it with `trap: jmp trap`) and add a one-line test to `tests/odin/Components/topLevel/asm_tests.odin`. The full syntax is at the top of `asm_runner.odin`.

`xa` can't assemble unofficial opcodes, so `#include "./6502-code/unofficial_opcodes.asm"` and write them as macros named after their `PcState`, e.g. `SLO_ZPG($10)` or `ANC_IMMa($80)`.

## Structure

- odin testbenches are in `tests/odin`.
- `pictures/Datapath.svg` shows the datapath in `verilog/topLevel.sv`: registers, muxes, and what drives each bus.
- SystemVerilog files go in the `verilog` folder.
- All compiled objects go in the `obj_dir` folder (run `make` first)
- Test 6502 programs go in the `6502-code` folder

## Unofficial opcodes

Implemented and tested, matching the NMOS 6502 in the Ricoh 2A03/2A07 (no decimal mode):

- ANC, ALR, ARR, AXS, SBC `$eb` (`unofficial_imm.test.asm`)
- SLO, RLA, SRE, RRA, DCP, ISC in every addressing mode (`unofficial_rmw.test.asm`)
- LAX and SAX in every addressing mode except LAX #imm (`unofficial_imm.test.asm`, `unofficial_lax_sax.test.asm`)

Reference: https://www.oxyron.de/html/opcodes02.html

## Left to implement

- The unstable opcodes are deliberately left out: XAA, LAS, AHX (SHA), SHX, SHY, TAS. LAX #imm is decoded as A = X = imm but not tested, since real chips differ.
- The unofficial NOPs and KIL aren't decoded yet; they send the CPU to its ERROR state.
