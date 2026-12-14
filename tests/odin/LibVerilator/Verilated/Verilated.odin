package Verilated

foreign import Verilated_lib {"../../../../obj_dir/libverilated.a", "../../../../obj_dir/VerilatorStatic.binding.a"}

@(default_calling_convention = "c")
foreign Verilated_lib {
	@(link_name = "Verilated_traceEverOn")
	traceEverOn :: proc(flag: bool) ---
}
