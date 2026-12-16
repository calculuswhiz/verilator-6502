# sv-6502

A 6502 CPU in SystemVerilog. It implements the NMOS 6502 as found in the NES's Ricoh 2A03 and 2A07, which has no decimal mode: SED and CLD change the D flag, but ADC and SBC ignore it. It's only the CPU, without the rest of those chips (sound, DMA and so on), and it isn't the CMOS 65C02.

This project is a continuation on the work I did [here](https://github.com/calculuswhiz/xilinx-6502). That project is very outdated and broken, but maybe you can use some of the xilinx stuff for easier setup.

This is a purely digital SystemVerilog simulation. It is not a hardware copy of a 6502. It has different architecture, for example:
- Each CPU instance keeps all its own state, so several can run side by side.
- Unofficial opcodes mostly reuse the official ones' ALU ops. Only ALR and ARR have their own.

## Requirements

- Verilator
- clang++ **From LLVM**. In particular, don't use the MacOS one.
  - This is being used to generate C bindings for use with languages that support it
- odin. If you don't like Odin, the provided C bindings (built in makefile) should make it easier to bind to whatever language you want that supports C interfacing. However, the tests are written in Odin.
- xa assembler. Builds the asm files into a memory map
- Optional: Surfer, or another VCD viewer, to look at waveforms

On macOS with Homebrew:

    brew install verilator llvm odin xa surfer

Homebrew doesn't put LLVM's `clang++` on your `PATH`. Do it yourself, and add this to your `~/.zshrc` to keep it:

    export PATH="$(brew --prefix llvm)/bin:$PATH"

## Building and testing

Run everything from the top folder of the repo. First, build:

    make

Then run all the tests:

    odin test ./tests/odin/TestRunner -all-packages

Run `make` again whenever you change the Verilog, or the tests will use the old CPU. Changes to the tests and to the `.asm` programs don't need it. After upgrading Verilator, run `make clean` first.

To test a single component, e.g., ALU (`cpu_6502` is the whole CPU):

    odin test ./tests/odin/Components/ALU

To run a single test, give its package and name:

    odin test ./tests/odin/Components/cpu_6502 -define:ODIN_TEST_NAMES=cpu_6502.asm_stack

### CPU tests

Each program in `6502-code/ROM/*.test.asm` states its expected results in its own comments:

    lda #$00          ; expect A=$00 P=Z
    sta $0200         ; expect [$0200]=$00
    bcs target        ; expect PC=target cycles=3

Every instruction's cycle count is also checked against `scripts/6502_opcode_cycles.csv`. Failures point at the source line:

    6502-code/ROM/stack.test.asm:13: `pha`: [$01ff] expected $ff, got $00

To add a program, write the `.asm` (end it with `trap: jmp trap`) and add a one-line test to `tests/odin/Components/cpu_6502/asm_tests.odin`. The full syntax is at the top of `asm_runner.odin`.

Tests can also drive the interrupt and RDY lines in a chosen cycle of an instruction, and say which interrupt follows it:

    nop               ; expect irq@1 irq_off@2 int=IRQ
    nop               ; expect stall@2 resume@5 cycles=5

`xa` can't assemble unofficial opcodes, so `#include "./6502-code/unofficial_opcodes.asm"` and write them as macros named after their `PcState`, e.g. `SLO_ZPG($10)` or `ANC_IMMa($80)`.

### nestest

    make nestest

This downloads Kevin Horton's [nestest](https://www.nesdev.org/wiki/Emulator_tests) ROM and the log of a good run into `obj_dir`, then compares the registers and cycle count with the log before every instruction. It covers every official opcode except BRK and CLI, and most unofficial ones, but no interrupts. The ROM isn't part of this repo. Once downloaded, it runs with the other tests too; until then they skip it with a warning. `make clean` deletes the download, so run `make nestest` again after it.

### Waveforms

Each CPU test program writes a waveform to `vcd_out`, named after the program:

    surfer vcd_out/stack_test.vcd

`make` deletes them, and so does `make nestest`. Running all the tests writes them again. To see the CPU's states by name in Surfer, copy `filters/6502-state.toml` into its `mappings` folder (`~/Library/Application Support/org.surfer-project.surfer/mappings` on macOS, `~/.config/surfer/mappings` on Linux) and choose `6502-state` as the format of `dbg_state_out`.

## Structure

- odin testbenches are in `tests/odin`.
- `pictures/Datapath.svg` shows the datapath in `verilog/cpu_6502.sv`: registers, muxes, and what drives each bus.
- SystemVerilog files go in the `verilog` folder.
- All compiled objects go in the `obj_dir` folder, which `make` creates
- Test 6502 programs go in the `6502-code` folder
- `scripts` has the opcode tables, the list of CPU states, and the generators that turn them into SystemVerilog and Odin. It also has the one that writes the C and Odin bindings, which `make` runs. The Odin bindings link the model's libraries from `obj_dir` by default. To link another build of a model, such as one Verilated without `--trace`, pass its folder relative to the bindings file: `-define:V<module>_LIB_DIR=<folder>`.
- `filters` has the state names for Surfer.

## Interrupts and reset

`nmi_n` and `irq_n` are inputs to `cpu_6502`, active low like the 6502's pins. Tie them to 1 if you don't use them. They are sampled on the rising edge of `clk`, which ends a cycle. NMI is taken once per falling edge, and IRQ for as long as its line is low and I is clear.

The timing follows the NMOS 6502, including the late effect of CLI, SEI and PLP, the rules for branches, and an NMI taking over the vector of a BRK or IRQ. `verilog/cpu_interrupts.sv` has the details.

Reset sets I and takes 3 off S, so S is `$fd` after power-on. It takes 3 cycles, not the 6502's 7.

Reference: https://www.nesdev.org/wiki/CPU_interrupts

## Stalling the CPU

While `rdy` is low the CPU repeats a read cycle instead of finishing it, so nothing inside it changes. It ignores `rdy` during writes, as the NMOS 6502 does, so it is stalled when `rdy` is 0 and `mem_rw` is 1. Tie `rdy` to 1 if you don't use it.

For DMA like the NES's, pull `rdy` low, wait for `mem_rw` to be 1, and the bus is yours from that cycle until you raise `rdy` again. The CPU keeps driving `mem_address` with the address it's waiting to read, so select your own address outside it. What's on `mem_rdata` meanwhile doesn't matter.

Set `rdy`, `nmi_n` and `irq_n` for a cycle before `clk` falls in it, and keep them until it next rises.

## Unofficial opcodes

Implemented and tested, matching the NMOS 6502 in the Ricoh 2A03/2A07 (no decimal mode):

- ANC, ALR, ARR, AXS, SBC `$eb` (`unofficial_imm.test.asm`)
- SLO, RLA, SRE, RRA, DCP, ISC in every addressing mode (`unofficial_rmw.test.asm`)
- NOP in every addressing mode (`unofficial_nop.test.asm`)
- LAX and SAX in every addressing mode except LAX #imm (`unofficial_imm.test.asm`, `unofficial_lax_sax.test.asm`)
- KIL, which jams the CPU until reset (`jam_tests.odin`). `dbg_jammed` goes high so that an emulator can tell.

Reference: https://www.oxyron.de/html/opcodes02.html

## Left to implement

- The unstable opcodes are deliberately left out: XAA, LAS, AHX (SHA), SHX, SHY, TAS. They jam the CPU, like KIL. LAX #imm is decoded as A = X = imm but not tested, since real chips differ.
