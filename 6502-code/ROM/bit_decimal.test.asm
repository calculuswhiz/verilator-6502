#include "./6502-code/ram_setup.asm"

; BIT zero page (BIT absolute is in flags_branch), SED and CLD.
; BIT copies bits 7 and 6 of memory into N and V, and sets Z from A AND memory.
; There is no decimal mode (as on the NES's 2A03). SED and CLD only change the
; D flag, and ADC/SBC stay binary.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  lda #%11000000
  sta $10
  lda #%01000000
  sta $11
  lda #%10000001
  sta $12

  lda #$ff
  bit $10           ; expect A=$ff P=NV
  lda #$3f
  bit $10           ; expect P=NVZ ; A AND M is 0
  lda #$40
  bit $11           ; expect P=V
  lda #$01
  bit $12           ; expect P=N
  lda #$00
  bit $12           ; expect P=NZ
  ; BIT leaves A and C alone
  sec
  lda #$81
  bit $11           ; expect A=$81 P=VZC

  clv
  clc
  lda #$09          ; expect P=-
  sed               ; expect P=D
  adc #$01          ; expect A=$0a P=D ; binary, BCD would give $10
  sec
  sbc #$01          ; expect A=$09 P=DC
  cld               ; expect P=C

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
