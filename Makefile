ASM_SRCS = $(wildcard ./6502-code/ROM/*.asm)
ASM_PROGS = $(patsubst ./6502-code/ROM/%.asm,%,$(ASM_SRCS))

CFLAGS = -std=c++23
ifdef DEBUG
  CFLAGS += -glldb -O0 -DDEBUG
endif
VERILATOR_FLAGS += -CFLAGS $(CFLAGS)

# IMPORTANT: If on mac, make sure you are using llvm's clang.
CXX := clang++

# Where this machine's Verilator keeps its headers
VERILATOR_INCLUDE := $(shell verilator --getenv VERILATOR_ROOT)/include

# Git doesn't track empty folders, so a fresh clone has neither. obj_dir is for
# everything built here, and the tests write their waveforms to vcd_out.
$(shell mkdir -p ./obj_dir ./vcd_out)

# Steps that don't depend on each other run at the same time, up to JOBS at
# once. Use `make JOBS=1` to run them one by one, with their output in order.
JOBS ?= $(shell sysctl -n hw.ncpu 2>/dev/null || nproc 2>/dev/null || echo 4)
MAKEFLAGS += -j$(JOBS)

# What this builds is listed at the end, after the variables it uses.
.PHONY: all
all:
	rm -f ./vcd_out/*.vcd

# verilate-<module> turns a module into C++, and lib<module>.a then compiles only
# its model (libV<module>.a). `make verilate` does the first step for them all.
# These targets never exist as files, so they always run; Verilator's own
# up-to-date check (which also tracks the package files) skips unchanged ones.
# Not using `verilator --build`: it also rebuilds the shared runtime
# (libverilated.a) every time any module is re-verilated.
MODULES = ALU CountReg PC SPReg cpu_6502
# Shared types live in SystemVerilog packages. Verilator must read a package
# before anything that imports it, so they go first on every command line,
# and --top-module keeps the output named after the module, not the first file.
# cpu_pkg goes first because control_pkg uses its types.
PACKAGES = ./verilog/pkg/cpu_pkg.sv \
	$(filter-out ./verilog/pkg/cpu_pkg.sv,$(sort $(wildcard ./verilog/pkg/*.sv)))
VERILATE_TARGETS = $(MODULES:%=verilate-%)
MODEL_TARGETS = $(MODULES:%=./obj_dir/lib%.a)

.PHONY: verilate $(VERILATE_TARGETS)
verilate: $(VERILATE_TARGETS)
$(VERILATE_TARGETS): verilate-%:
	verilator --cc -Wall --trace --trace-structs --top-module $* -I"./verilog" \
		-I$(VERILATOR_INCLUDE) \
		$(PACKAGES) ./verilog/$*.sv $(VERILATOR_FLAGS)

# Models are compiled at the same time in one folder, and Verilator's makefiles
# read every .d file there, even one another model is still writing. Setting
# DEPS limits each to its own.
.PHONY: $(MODEL_TARGETS)
$(MODEL_TARGETS): ./obj_dir/lib%.a: verilate-%
	$(MAKE) -C obj_dir -f V$*.mk libV$*.a CXX=$(CXX) \
		DEPS='$$(wildcard V$*.d V$*__*.d)'

# Verilator's C++ runtime, shared by every model. It doesn't depend on any
# design, so build it once (via any module's generated makefile) and leave it.
# It's the slowest step, so it only waits for that makefile, not for a model.
./obj_dir/libverilated.a: | verilate-ALU
	$(MAKE) -C obj_dir -f VALU.mk libverilated.a CXX=$(CXX) \
		DEPS='$$(wildcard verilated*.d)'

./obj_dir/VerilatedContext.binding.a: ./tests/bindings/VerilatedContext.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatedContext.binding.cpp \
		-I$(VERILATOR_INCLUDE) \
		-I./obj_dir \
		-o ./obj_dir/VerilatedContext.binding.o
	ar rcs ./obj_dir/VerilatedContext.binding.a ./obj_dir/VerilatedContext.binding.o
./obj_dir/VerilatedVcdC.binding.a: ./tests/bindings/VerilatedVcdC.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatedVcdC.binding.cpp \
		-I$(VERILATOR_INCLUDE) \
		-I./obj_dir \
		-o ./obj_dir/VerilatedVcdC.binding.o
	ar rcs ./obj_dir/VerilatedVcdC.binding.a ./obj_dir/VerilatedVcdC.binding.o
./obj_dir/VerilatorStatic.binding.a: ./tests/bindings/VerilatorStatic.binding.cpp
	clang++ -fPIC -c ./tests/bindings/VerilatorStatic.binding.cpp \
		-I$(VERILATOR_INCLUDE) \
		-I./obj_dir \
		-o ./obj_dir/VerilatorStatic.binding.o
	ar rcs ./obj_dir/VerilatorStatic.binding.a ./obj_dir/VerilatorStatic.binding.o

# Writes a model's C bindings and matching Odin declarations from its header
# (port list included), so neither side is kept in sync by hand.
GEN_BINDINGS = ./obj_dir/generateBindings
$(GEN_BINDINGS): ./scripts/generateBindings.odin
	odin build ./scripts/generateBindings.odin -file -out:$@

# Verilating a module writes its header. This recipe does nothing, but make only
# looks at the header again if there is one, so that the bindings are rebuilt
# when Verilator rewrote the header and not otherwise.
MODEL_HEADERS = $(MODULES:%=./obj_dir/V%.h)
$(MODEL_HEADERS): ./obj_dir/V%.h: verilate-%
	@:

BINDING_TARGETS = $(MODULES:%=./obj_dir/V%.binding.a)
$(BINDING_TARGETS): ./obj_dir/V%.binding.a: ./obj_dir/V%.h $(GEN_BINDINGS)
	$(GEN_BINDINGS) $* ./obj_dir/V$*.h ./obj_dir/V$*.binding.cpp \
		./tests/odin/Components/$*/bindings.generated.odin $*
	clang++ -fPIC -c ./obj_dir/V$*.binding.cpp \
		-I$(VERILATOR_INCLUDE) \
		-I./obj_dir \
		-o ./obj_dir/V$*.binding.o
	ar rcs $@ ./obj_dir/V$*.binding.o

.PHONY: assemble
assemble: $(ASM_PROGS)

%: ./6502-code/ROM/%.asm
	xa ./6502-code/ROM/$@.asm -o ./obj_dir/$@.o65

# nestest, a 6502 test ROM by Kevin Horton, and the log of a good run. They aren't
# ours, so they're downloaded instead of kept here, and checked against a hash.
NESTEST_URL = https://raw.githubusercontent.com/christopherpow/nes-test-roms/95d8f621ae55cee0d09b91519a8989ae0e64753b/other
./obj_dir/nestest.nes: NESTEST_SHA = f67d55fd6b3cf0bad1cc85f1df0d739c65b53e79cecb7fea8f77ec0eadab0004
./obj_dir/nestest.log: NESTEST_SHA = 442c4dd5539c7e88b3fd73c7b732a7eadbd22b47c2cd9e58397ef147f64f6f8f
./obj_dir/nestest.nes ./obj_dir/nestest.log:
	curl -fsSL --max-time 60 -o $@.tmp $(NESTEST_URL)/$(@F)
	echo "$(NESTEST_SHA)  $@.tmp" | shasum -a 256 -c -
	mv $@.tmp $@

# Once downloaded, it also runs with all the other tests
.PHONY: nestest
nestest: all ./obj_dir/nestest.nes ./obj_dir/nestest.log
	odin test ./tests/odin/Components/cpu_6502 -define:ODIN_TEST_NAMES=cpu_6502.nestest

clean:
	rm -f obj_dir/*

RUNTIME_BINDINGS = ./obj_dir/VerilatedContext.binding.a \
	./obj_dir/VerilatedVcdC.binding.a \
	./obj_dir/VerilatorStatic.binding.a

all: assemble $(MODEL_TARGETS) ./obj_dir/libverilated.a \
	$(RUNTIME_BINDINGS) $(BINDING_TARGETS)
