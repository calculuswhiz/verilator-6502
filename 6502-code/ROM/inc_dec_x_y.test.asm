#include "./6502-code/ram_setup.asm"

; Test INX DEX INY DEY

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  inx               ; expect X=$01
  dex               ; expect X=$00 P=Z
  dex               ; expect X=$ff P=N
  inx               ; expect X=$00 P=Z
  ldx #$7f
  inx               ; expect X=$80 P=N

  iny               ; expect Y=$01
  dey               ; expect Y=$00 P=Z
  dey               ; expect Y=$ff P=N
  iny               ; expect Y=$00 P=Z
  ldy #$7f
  iny               ; expect Y=$80 P=N

trap:
  jmp trap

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
