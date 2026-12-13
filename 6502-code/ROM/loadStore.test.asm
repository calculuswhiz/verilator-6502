#include "./6502-code/ram_setup.asm"

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I

  ; Absolute loads
  lda zero          ; expect A=$00 P=Z
  lda negative      ; expect A=$80 P=N

  ldx zero          ; expect X=$00 P=Z
  ldx negative      ; expect X=$80 P=N

  ldy zero          ; expect Y=$00 P=Z
  ldy negative      ; expect Y=$80 P=N

  ; Immediate loads
  lda #$0           ; expect A=$00 P=Z
  lda #$80          ; expect A=$80 P=N
  ldx #0            ; expect X=$00 P=Z
  ldx #$80          ; expect X=$80 P=N
  ldy #0            ; expect Y=$00 P=Z
  ldy #$80          ; expect Y=$80 P=N

  ; Zero page stores
  lda #1
  ldx #2
  ldy #3
  sta $00           ; expect [$00]=$01
  stx $01           ; expect [$01]=$02
  sty $02           ; expect [$02]=$03

  ; Zero page loads, rotating $02, $03, $01 into A, X, Y
  lda $01           ; expect A=$02
  ldx $02           ; expect X=$03
  ldy $00           ; expect Y=$01

  ; Absolute stores
  sta program_RAM       ; expect [$0200]=$02
  stx program_RAM + 1   ; expect [$0201]=$03
  sty program_RAM + 2   ; expect [$0202]=$01

  ; Zero page indexed loads
  lda #0
  ldx #0
  ldy #0
  lda $00,X         ; expect A=$01
  ldy $00,X         ; expect Y=$01
  ; $03 is uninitialized, so assume 0
  ldx #$03
  lda $00,X         ; expect A=$00 P=Z
  ldy $00,X         ; expect Y=$00 P=Z
  ldx $00,Y         ; expect X=$01 P=- ; Y points to 0 now
  ldy #$03
  ldx $00,Y         ; expect X=$00 P=Z

  ; Absolute indexed
  ldx #02
  lda $0200,X       ; expect A=$01 ; M[$0202]
  lda $01ff,X       ; expect A=$03 ; M[$0201], crosses a page

  ; Indexed indirect (d, x)
  ; Point $00 at $fffd, the reset vector's high byte
  lda #$fd
  sta $00
  lda #$ff
  sta $01
  ldx #0
  /*
    PEEK(
      {PEEK(arg + X + 1), PEEK(arg + X)}
    )
  */
  lda ($00, X)      ; expect A=$80

  ; Indirect indexed (d),y
  lda #00
  ldy #00
  /*
    PEEK(
      PEEK({arg + 1, arg}) + Y
    )
  */
  lda ($00), Y      ; expect A=$80
  lda #00
  ldy #03
  lda ($00), Y      ; expect A=$fd ; crosses a page

trap:
  jmp trap

zero:
  .byte $00
negative:
  .byte $80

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
