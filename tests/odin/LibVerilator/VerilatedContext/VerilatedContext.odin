package VerilatedContext

foreign import VerilatedContext_lib {"../../../../obj_dir/libverilated.a", "../../../../obj_dir/VerilatedContext.binding.a"}

VerilatedContext_Ptr :: distinct rawptr

@(default_calling_convention = "c")
foreign VerilatedContext_lib {
	@(link_name = "VerilatedContext_create")
	create :: proc() -> VerilatedContext_Ptr ---
	@(link_name = "VerilatedContext_destroy")
	destroy :: proc(instance: VerilatedContext_Ptr) ---
}
