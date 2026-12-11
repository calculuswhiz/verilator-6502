package scripts

/*
Generates the C bindings for a Verilated model, and the Odin declarations for them,
from the model's header (obj_dir/V<module>.h). Run by the Makefile:

	generateBindings <module> <V<module>.h> <out.cpp> <out.odin> <odin package>

The model is a C++ class, so it stays behind an opaque handle with C wrappers for
create/destroy/eval/trace. Ports are exposed as pointers instead of one getter or
setter each: `ports(handle)` returns a struct pointing at every port, valid until
destroy().
*/

import "core:fmt"
import "core:os"
import "core:path/filepath"
import "core:strconv"
import "core:strings"

@(private = "file")
Port :: struct {
	name:      string, // as in C++
	odin_name: string, // name, with `_` appended if it is an Odin keyword
	direction: string, // "input", "output", "inout"
	msb, lsb:  int,
	cpp_type:  string,
	odin_type: string,
}

main :: proc() {
	if len(os.args) != 6 {
		fmt.eprintln("usage: generateBindings <module> <V<module>.h> <out.cpp> <out.odin> <odin package>")
		os.exit(2)
	}
	module, headerPath, cppPath, odinPath, odinPackage :=
		os.args[1], os.args[2], os.args[3], os.args[4], os.args[5]
	model := fmt.aprintf("V%s", module)

	header, err := os.read_entire_file(headerPath, context.allocator)
	if err != nil {
		fmt.eprintfln("can't read %s: %v", headerPath, err)
		os.exit(1)
	}

	ports: [dynamic]Port
	for raw in strings.split_lines(string(header)) {
		line := strings.trim_space(raw)
		if !strings.has_prefix(line, "VL_IN") && !strings.has_prefix(line, "VL_OUT") do continue
		port, ok := parse_port(line)
		if !ok {
			fmt.eprintfln("%s: can't parse port declaration `%s`", headerPath, line)
			os.exit(1)
		}
		append(&ports, port)
	}
	if len(ports) == 0 {
		fmt.eprintfln("%s: no ports found", headerPath)
		os.exit(1)
	}

	// The Odin file links the archive by a path relative to itself.
	outDir := filepath.dir(cppPath)
	archiveRel := relative_to(odinPath, fmt.tprintf("%s/%s.binding.a", outDir, model))
	modelRel := relative_to(odinPath, fmt.tprintf("%s/lib%s.a", outDir, model))

	header_comment := fmt.tprintf("GENERATED from %s by scripts/generateBindings.odin. DO NOT EDIT.", headerPath)
	write_if_changed(cppPath, gen_cpp(model, ports[:], header_comment))
	vcdImport := relative_to(odinPath, VCD_PACKAGE)
	write_if_changed(odinPath, gen_odin(model, odinPackage, archiveRel, modelRel, vcdImport, ports[:], header_comment))
}

@(private = "file")
ODIN_KEYWORDS := [?]string {
	"asm", "auto_cast", "bit_field", "bit_set", "break", "case", "cast", "context",
	"continue", "defer", "distinct", "do", "dynamic", "else", "enum", "fallthrough",
	"false", "for", "foreign", "if", "import", "in", "map", "matrix", "nil", "not_in",
	"or_break", "or_continue", "or_else", "or_return", "package", "proc", "return",
	"struct", "switch", "transmute", "true", "typeid", "union", "using", "when", "where",
}

// Odin package wrapping VerilatedVcdC, for trace()'s parameter. Relative to the
// repo root, which is where make runs this.
@(private = "file")
VCD_PACKAGE :: "tests/odin/LibVerilator/VerilatedVcdC"

// `VL_IN8(&a,7,0);`, `VL_OUT16(&pc,15,0);`, `VL_INW(&w,95,0,3);`
@(private = "file")
parse_port :: proc(line: string) -> (p: Port, ok: bool) {
	open := strings.index_byte(line, '(')
	close := strings.last_index_byte(line, ')')
	if open < 0 || close < open do return
	macro := line[:open]
	args := strings.split(line[open + 1:close], ",")
	if len(args) < 3 do return

	p.name = strings.trim_left(strings.trim_space(args[0]), "&")
	p.odin_name = p.name
	for kw in ODIN_KEYWORDS {
		if p.name == kw {
			p.odin_name = fmt.aprintf("%s_", p.name)
		}
	}
	p.msb = strconv.parse_int(strings.trim_space(args[1]), 10) or_return
	p.lsb = strconv.parse_int(strings.trim_space(args[2]), 10) or_return

	size: string
	switch {
	case strings.has_prefix(macro, "VL_INOUT"):
		p.direction, size = "inout", macro[len("VL_INOUT"):]
	case strings.has_prefix(macro, "VL_IN"):
		p.direction, size = "input", macro[len("VL_IN"):]
	case strings.has_prefix(macro, "VL_OUT"):
		p.direction, size = "output", macro[len("VL_OUT"):]
	case:
		return
	}

	switch size {
	case "8":
		p.cpp_type, p.odin_type = "uint8_t", "u8"
	case "16":
		p.cpp_type, p.odin_type = "uint16_t", "u16"
	case "":
		p.cpp_type, p.odin_type = "uint32_t", "u32"
	case "64":
		p.cpp_type, p.odin_type = "uint64_t", "u64"
	case "W":
		// VlWide<words>: an array of 32-bit words, least significant first
		if len(args) < 4 do return
		words := strconv.parse_int(strings.trim_space(args[3]), 10) or_return
		p.cpp_type, p.odin_type = "uint32_t", fmt.aprintf("[%d]u32", words)
	case:
		return
	}
	return p, true
}

@(private = "file")
gen_cpp :: proc(model: string, ports: []Port, header_comment: string) -> string {
	b := strings.builder_make()
	w :: fmt.sbprintf
	w(&b, "// %s\n\n", header_comment)
	w(&b, "#include \"%s.h\"\n#include \"verilated_vcd_c.h\"\n#include <cstdint>\n\n", model)
	w(&b, "extern \"C\" {{\nstruct %s_Handle;\n\n", model)

	w(&b, "struct %s_Ports {{\n", model)
	for p in ports {
		w(&b, "  %s *%s;\n", p.cpp_type, p.name)
	}
	w(&b, "};\n\n")

	w(&b, "%s_Handle *%s_create() {{\n  return reinterpret_cast<%s_Handle *>(new %s());\n}\n\n", model, model, model, model)
	w(&b, "void %s_destroy(%s_Handle *h) {{ delete reinterpret_cast<%s *>(h); }\n\n", model, model, model)
	w(&b, "void %s_eval(%s_Handle *h) {{ reinterpret_cast<%s *>(h)->eval(); }\n\n", model, model, model)
	w(&b, "void %s_trace(%s_Handle *h, void *vcd, int levels) {{\n", model, model)
	w(&b, "  reinterpret_cast<%s *>(h)->trace(reinterpret_cast<VerilatedVcdC *>(vcd), levels);\n}\n\n", model)

	w(&b, "%s_Ports %s_ports(%s_Handle *h) {{\n  auto *m = reinterpret_cast<%s *>(h);\n  return {{\n", model, model, model, model)
	for p in ports {
		if strings.has_prefix(p.odin_type, "[") {
			w(&b, "      reinterpret_cast<uint32_t *>(&m->%s),\n", p.name)
		} else {
			w(&b, "      &m->%s,\n", p.name)
		}
	}
	w(&b, "  };\n}\n}\n\n")

	w(&b, "// Verilator's runtime needs this when there is no SystemC\n")
	w(&b, "extern double sc_time_stamp() __attribute__((weak));\ndouble sc_time_stamp() {{ return 0.0; }\n")
	return strings.to_string(b)
}

@(private = "file")
gen_odin :: proc(
	model, pkg, archiveRel, modelRel, vcdImport: string,
	ports: []Port,
	header_comment: string,
) -> string {
	b := strings.builder_make()
	w :: fmt.sbprintf
	w(&b, "package %s\n\n// %s\n\n", pkg, header_comment)
	w(&b, "import \"%s\"\n\n", vcdImport)
	w(&b, "foreign import %s_lib {{\"system:c++\", \"%s\", \"%s\"}\n\n", model, archiveRel, modelRel)
	w(&b, "%s :: distinct rawptr\n\n", model)

	nameWidth := 0
	for p in ports do nameWidth = max(nameWidth, len(p.odin_name))
	w(&b, "// Pointers to every port of the model. Valid until destroy().\n")
	w(&b, "%s_Ports :: struct {{\n", model)
	for p in ports {
		w(&b, "\t%s:%s ^%s, // %s [%d:%d]\n", p.odin_name, strings.repeat(" ", nameWidth - len(p.odin_name)), p.odin_type, p.direction, p.msb, p.lsb)
	}
	w(&b, "}\n\n")

	w(&b, "@(default_calling_convention = \"c\", link_prefix = \"%s_\")\n", model)
	w(&b, "foreign %s_lib {{\n", model)
	w(&b, "\tcreate :: proc() -> %s ---\n", model)
	w(&b, "\tdestroy :: proc(instance: %s) ---\n", model)
	w(&b, "\teval :: proc(instance: %s) ---\n", model)
	w(&b, "\ttrace :: proc(instance: %s, vcd: VerilatedVcdC.ptr, levels: i32) ---\n", model)
	w(&b, "\tports :: proc(instance: %s) -> %s_Ports ---\n", model, model)
	w(&b, "}\n")
	return strings.to_string(b)
}

// Path of `target` as seen from the directory containing `fromFile`.
@(private = "file")
relative_to :: proc(fromFile, target: string) -> string {
	rel, err := filepath.rel(filepath.dir(fromFile), target)
	if err != nil {
		fmt.eprintfln("can't relate %s to %s: %v", fromFile, target, err)
		os.exit(1)
	}
	return rel
}

// Keeps mtimes (and so rebuilds) stable when nothing changed.
@(private = "file")
write_if_changed :: proc(path, content: string) {
	if old, err := os.read_entire_file(path, context.allocator); err == nil && string(old) == content {
		return
	}
	if err := os.write_entire_file(path, content); err != nil {
		fmt.eprintfln("can't write %s: %v", path, err)
		os.exit(1)
	}
}
