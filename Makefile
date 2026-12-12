ASM_SRCS = $(wildcard ./6502-code/ROM/*.asm)
ASM_PROGS = $(patsubst ./6502-code/ROM/%.asm,%,$(ASM_SRCS))

CFLAGS = -std=c++23
ifdef DEBUG
  CFLAGS += -glldb -O0 -DDEBUG
endif
VERILATOR_FLAGS += -CFLAGS $(CFLAGS)

# IMPORTANT: If on mac, make sure you are using llvm's clang.
CXX := clang++

.PHONY: all
all:
	rm -f ./vcd_out/*.vcd
	make assemble

	make ./obj_dir/libALU.a
	make ./obj_dir/libCountReg.a
	make ./obj_dir/libPC.a
	make ./obj_dir/libSPReg.a
	make ./obj_dir/libtopLevel.a
	make ./obj_dir/libverilated.a

	make ./obj_dir/VerilatedContext.binding.a
	make ./obj_dir/VerilatedVcdC.binding.a
	make ./obj_dir/VerilatorStatic.binding.a
	make ./obj_dir/VALU.binding.a
	make ./obj_dir/VCountReg.binding.a
	make ./obj_dir/VPC.binding.a
	make ./obj_dir/VSPReg.binding.a
	make ./obj_dir/VtopLevel.binding.a

# Verilate a module, then compile only its model (libV<module>.a).
# These targets never exist as files, so they always run; Verilator's own
# up-to-date check (which also tracks the package files) skips unchanged ones.
# Not using `verilator --build`: it also rebuilds the shared runtime
# (libverilated.a) every time any module is re-verilated.
MODULES = ALU CountReg PC SPReg topLevel
# Shared types live in SystemVerilog packages. Verilator must read a package
# before anything that imports it, so they go first on every command line,
# and --top-module keeps the output named after the module, not the first file.
# cpu_pkg goes first because control_pkg uses its types.
PACKAGES = ./verilog/pkg/cpu_pkg.sv \
	$(filter-out ./verilog/pkg/cpu_pkg.sv,$(sort $(wildcard ./verilog/pkg/*.sv)))
MODEL_TARGETS = $(MODULES:%=./obj_dir/lib%.a)
JOBS ?= $(shell sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 4)

.PHONY: $(MODEL_TARGETS)
$(MODEL_TARGETS): ./obj_dir/lib%.a:
	verilator --cc -Wall --trace --trace-structs --top-module $* -I"./verilog" \
		-I/opt/homebrew/Cellar/verilator/5.054/share/verilator/include \
		$(PACKAGES) ./verilog/$*.sv $(VERILATOR_FLAGS)
	make -C obj_dir -f V$*.mk libV$*.a -j$(JOBS)

# Verilator's C++ runtime, shared by every model. It doesn't depend on any
# design, so build it once (via any module's generated makefile) and leave it.
./obj_dir/libverilated.a: | ./obj_dir/libALU.a
	make -C obj_dir -f VALU.mk libverilated.a -j$(JOBS)

./obj_dir/VerilatedContext.binding.a: ./tests/bindings/VerilatedContext.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatedContext.binding.cpp \
		-I/opt/homebrew/Cellar/verilator/5.054/share/verilator/include \
		-I./obj_dir \
		-o ./obj_dir/VerilatedContext.binding.o
	ar rcs ./obj_dir/VerilatedContext.binding.a ./obj_dir/VerilatedContext.binding.o
./obj_dir/VerilatedVcdC.binding.a: ./tests/bindings/VerilatedVcdC.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatedVcdC.binding.cpp \
		-I/opt/homebrew/Cellar/verilator/5.054/share/verilator/include \
		-I./obj_dir \
		-o ./obj_dir/VerilatedVcdC.binding.o
	ar rcs ./obj_dir/VerilatedVcdC.binding.a ./obj_dir/VerilatedVcdC.binding.o
./obj_dir/VerilatorStatic.binding.a: ./tests/bindings/VerilatorStatic.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatorStatic.binding.cpp \
		-I/opt/homebrew/Cellar/verilator/5.054/share/verilator/include \
		-I./obj_dir \
		-o ./obj_dir/VerilatorStatic.binding.o
	ar rcs ./obj_dir/VerilatorStatic.binding.a ./obj_dir/VerilatorStatic.binding.o

# Writes a model's C bindings and matching Odin declarations from its header
# (port list included), so neither side is kept in sync by hand.
GEN_BINDINGS = ./obj_dir/generateBindings
$(GEN_BINDINGS): ./scripts/generateBindings.odin
	odin build ./scripts/generateBindings.odin -file -out:$@

BINDING_TARGETS = $(MODULES:%=./obj_dir/V%.binding.a)
$(BINDING_TARGETS): ./obj_dir/V%.binding.a: ./obj_dir/V%.h $(GEN_BINDINGS)
	$(GEN_BINDINGS) $* ./obj_dir/V$*.h ./obj_dir/V$*.binding.cpp \
		./tests/odin/Components/$*/bindings.generated.odin $*
	clang++ -fPIC -c ./obj_dir/V$*.binding.cpp \
		-I/opt/homebrew/Cellar/verilator/5.054/share/verilator/include \
		-I./obj_dir \
		-o ./obj_dir/V$*.binding.o
	ar rcs $@ ./obj_dir/V$*.binding.o

assemble: $(ASM_PROGS)

%: ./6502-code/ROM/%.asm
	xa ./6502-code/ROM/$@.asm -o ./obj_dir/$@.o65

clean:
	rm -f obj_dir/*
