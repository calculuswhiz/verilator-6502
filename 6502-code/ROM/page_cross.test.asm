#include "./6502-code/ram_setup.asm"

; Indexed reads that cross a page must use only the byte at the fixed address.
; The CPU first reads the same offset in the unfixed page, so that address
; holds a different byte here. Using it, even as well as the right one, gives
; a different result for every instruction below.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  ; $02f0 + $20 = $0310. The unfixed address is $0210.
  lda #$f5
  sta $0210
  lda #$42
  sta $0310

  ; Pointer at $70 -> $02f0
  lda #$f0
  sta $70
  lda #$02
  sta $71

  ldx #$20
  ldy #$20

  ; Absolute,X
  clc
  lda #$10
  adc $02f0,X       ; expect A=$52 P=-
  sec
  lda #$80
  sbc $02f0,X       ; expect A=$3e P=VC
  clv
  clc
  lda #$ff
  and $02f0,X       ; expect A=$42 P=-
  lda #$01
  ora $02f0,X       ; expect A=$43 P=-
  lda #$ff
  eor $02f0,X       ; expect A=$bd P=N

  ; Absolute,Y
  clc
  lda #$10
  adc $02f0,Y       ; expect A=$52 P=-
  sec
  lda #$80
  sbc $02f0,Y       ; expect A=$3e P=VC
  clv
  clc
  lda #$ff
  and $02f0,Y       ; expect A=$42 P=-
  lda #$01
  ora $02f0,Y       ; expect A=$43 P=-
  lda #$ff
  eor $02f0,Y       ; expect A=$bd P=N

  ; (Indirect),Y
  clc
  lda #$10
  adc ($70),Y       ; expect A=$52 P=-
  sec
  lda #$80
  sbc ($70),Y       ; expect A=$3e P=VC
  clv
  clc
  lda #$ff
  and ($70),Y       ; expect A=$42 P=-
  lda #$01
  ora ($70),Y       ; expect A=$43 P=-
  lda #$ff
  eor ($70),Y       ; expect A=$bd P=N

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
