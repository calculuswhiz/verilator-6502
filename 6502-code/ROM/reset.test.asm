#include "./6502-code/ram_setup.asm"

; 8000-fff9
start_program_ROM:
  ; The runner checks the boot sequence itself; these just run afterwards.
  nop               ; expect S=$fd P=I irq@1 ; I is set, so IRQ is ignored
  nop
  nop
  nop
  nop
  nop

trap: jmp trap

end_program_ROM:
  .dsb    $fffa - end_program_ROM

; fffa-fffb
NMI_vector:
  .word $0000
; fffc-fffd
RESET_vector:
  .word start_program_ROM
; fffe-ffff
IRQ_vector:
  .word $0000