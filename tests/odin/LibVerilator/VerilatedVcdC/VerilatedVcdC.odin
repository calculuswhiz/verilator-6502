package VerilatedVcdC

Ptr :: distinct rawptr

foreign import VerilatedVcdC_lib {"system:c++", "../../../../obj_dir/libverilated.a", "../../../../obj_dir/VerilatedVcdC.binding.a"}

@(default_calling_convention = "c")
foreign VerilatedVcdC_lib {
	VerilatedVcd_create :: proc() -> Ptr ---
	VerilatedVcd_destroy :: proc(instance: Ptr) ---

	VerilatedVcd_open :: proc(instance: Ptr, file_name: cstring) ---
	VerilatedVcd_dump :: proc(instance: Ptr, timestamp: int) ---
}
