#include "./6502-code/ram_setup.asm"

; PHA, PLA, PHP, PLP, TXS, TSX 		

; 8000-fff9
start_program_ROM:
  ldx #$ff
  txs               ; expect S=$ff

  lda #$ff
  ; Pushes
  pha               ; expect [$01ff]=$ff
  php               ; expect [$01fe]=$a0
  tsx               ; expect X=$fd

  ; Pulls
  pla               ; expect A=$a0
  plp               ; expect P=$ff S=$ff

  ; S wraps around within page one
  ldx #$00
  txs               ; expect S=$00
  lda #$5c
  pha               ; expect [$0100]=$5c S=$ff
  lda #$00
  pla               ; expect A=$5c S=$00 P=VBDIC ; PLA sets N and Z

  ; TSX sets N and Z from the new X
  tsx               ; expect X=$00 P=VBDIZC
  ldx #$80
  txs
  lda #$01
  tsx               ; expect X=$80 P=NVBDIC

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