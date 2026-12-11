#include "./6502-code/ram_setup.asm"

; 8000-fff9
start_program_ROM:

; Jump over trap, then come back to just after the JSR
jsr subroutine      ; expect PC=subroutine

trap:
  jmp trap

subroutine:
  rts               ; expect PC=trap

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

