package TestMap

import "core:fmt"
import "core:testing"

Test_Map :: struct {
	data:        ^[0x1_0000]u8,
	rom_address: u16,
}

init_map :: proc(initial_memory: ^[0x1_0000]u8, rom_start_address: u16) -> Test_Map {
	return Test_Map{initial_memory, rom_start_address}
}

read_map :: proc(test_map: Test_Map, address: u16) -> u8 {
	return test_map.data[address]
}

write_to_map :: proc(test_map: Test_Map, address: u16, data: u8) {
	if address < test_map.rom_address {
		test_map.data[address] = data
	}
}

dump_range :: proc(test_map: Test_Map, from: u16, to_inclusive: u16) {
	for i in from ..= to_inclusive {
		fmt.printf("%0x:%0x\n", i, read_map(test_map, i))
	}
}

@(test)
test_init_read :: proc(t: ^testing.T) {
	arr: [0x1_0000]u8
	arr[0x10] = 0x10

	test_map := init_map(&arr, 0x8000)
	val := read_map(test_map, 0x10)
	testing.expect_value(t, val, 0x10)
}

@(test)
test_ram_write :: proc(t: ^testing.T) {
	arr: [0x1_0000]u8

	test_map := init_map(&arr, 0x8000)
	write_to_map(test_map, 0x10, 0x10)
	val := read_map(test_map, 0x10)
	testing.expect_value(t, val, 0x10)
}

@(test)
test_rom_write :: proc(t: ^testing.T) {
	arr: [0x1_0000]u8

	test_map := init_map(&arr, 0x8000)
	write_to_map(test_map, 0x8000, 0x10)
	val := read_map(test_map, 0)
	testing.expect_value(t, val, 0)
}
