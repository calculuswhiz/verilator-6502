#include "./6502-code/ram_setup.asm"

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  lda #$ff
  tax               ; expect X=$ff P=N
  lda #$00
  tax               ; expect X=$00 P=Z

  lda #$ff
  tay               ; expect Y=$ff P=N
  lda #$00
  tay               ; expect Y=$00 P=Z

  ldx #$ff
  txa               ; expect A=$ff P=N
  ldx #$00
  txa               ; expect A=$00 P=Z

  ldy #$ff
  tya               ; expect A=$ff P=N
  ldy #$00
  tya               ; expect A=$00 P=Z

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