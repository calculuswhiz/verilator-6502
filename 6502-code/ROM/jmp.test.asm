#include "./6502-code/ram_setup.asm"

; 8000-fff9
start_program_ROM:

; Jump absolute, skipping over trap
jmp safe            ; expect PC=safe

trap:
  jmp trap

safe:
; JMP (ind) doesn't carry into the pointer's high byte (NMOS 6502). ($02ff)
; reads its target from $02ff and $0200, not $02ff and $0300.
  lda #<safe2
  sta $02ff
  lda #>safe2
  sta $0200
  lda #$00          ; decoy - a carry would jump into page zero
  sta $0300
  jmp ($02ff)       ; expect PC=safe2

safe2:
; Jump indirect, back to trap
  jmp (trap_addr)   ; expect PC=trap

trap_addr:
  .word trap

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

