#include "./6502-code/ram_setup.asm"

; Indexed modes not covered elsewhere, and their edge cases
;  LDA abs,Y  LDX abs,Y  LDY abs,X
;  STA zp,X  abs,X  abs,Y  (zp,X)  (zp),Y    STX zp,Y    STY zp,X
;  Absolute indexes of $80 and up (unsigned)
;  Zero page indexing and zero page pointers wrap within page zero.
;  Stores and read-modify-writes never take the page-cross cycle.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  ; Seed $02fe-$0300 for the absolute indexed loads
  lda #$00
  sta $02fe
  lda #$80
  sta $02ff
  lda #$7f
  sta $0300

  ; LDA abs,Y
  ldy #1
  lda $02fe,Y       ; expect A=$80 P=N
  ldy #2
  lda $02fe,Y       ; expect A=$7f P=- ; crosses a page
  ldy #0
  lda $02fe,Y       ; expect A=$00 P=Z

  ; LDX abs,Y
  ldy #1
  ldx $02fe,Y       ; expect X=$80 P=N
  ldy #2
  ldx $02fe,Y       ; expect X=$7f P=- ; crosses a page
  ldy #0
  ldx $02fe,Y       ; expect X=$00 P=Z

  ; LDY abs,X
  ldx #1
  ldy $02fe,X       ; expect Y=$80 P=N
  ldx #2
  ldy $02fe,X       ; expect Y=$7f P=- ; crosses a page
  ldx #0
  ldy $02fe,X       ; expect Y=$00 P=Z

  ; STA zp,X
  lda #$11
  ldx #$10
  sta $20,X         ; expect [$30]=$11
  ldx #$f0
  sta $20,X         ; expect [$10]=$11 [$0110]=$00 ; wraps to $10

  ; STY zp,X
  ldy #$22
  ldx #$01
  sty $30,X         ; expect [$31]=$22
  ldx #$ff
  sty $41,X         ; expect [$40]=$22 [$0140]=$00 ; wraps to $40

  ; STX zp,Y
  ldx #$33
  ldy #$02
  stx $50,Y         ; expect [$52]=$33
  ldy #$ff
  stx $61,Y         ; expect [$60]=$33 [$0160]=$00 ; wraps to $60

  ; Zero page indexed loads wrap too
  lda #$5a
  sta $08
  lda #$a5
  sta $0108
  lda #0
  ldx #$10
  lda $f8,X         ; expect A=$5a ; wraps to $08
  ldy #$10
  ldx $f8,Y         ; expect X=$5a ; wraps to $08
  ldx #$10
  ldy $f8,X         ; expect Y=$5a ; wraps to $08

  ; STA abs,X - always 5 cycles
  lda #$44
  ldx #$01
  sta $0280,X       ; expect [$0281]=$44
  ldx #$02
  sta $02ff,X       ; expect [$0301]=$44 ; crosses a page

  ; STA abs,Y - always 5 cycles
  lda #$55
  ldy #$01
  sta $0290,Y       ; expect [$0291]=$55
  ldy #$03
  sta $02ff,Y       ; expect [$0302]=$55 ; crosses a page

  ; Zero page pointers - $70 -> $0310, $72 -> $0320, $74 -> $03f0
  lda #$10
  sta $70
  lda #$03
  sta $71
  lda #$20
  sta $72
  lda #$03
  sta $73
  lda #$f0
  sta $74
  lda #$03
  sta $75

  ; STA (zp,X)
  lda #$66
  ldx #$02
  sta ($70,X)       ; expect [$0320]=$66
  ; The pointer's address wraps - ($f0,X) with X=$80 uses the pointer at $70
  lda #$67
  ldx #$80
  sta ($f0,X)       ; expect [$0310]=$67

  ; A pointer at $ff takes its high byte from $00, not $0100
  lda #$30
  sta $ff
  lda #$03
  sta $00
  lda #$01
  sta $0100
  lda #$77
  ldx #$00
  sta ($ff,X)       ; expect [$0330]=$77 [$0130]=$00
  lda #0
  lda ($ff,X)       ; expect A=$77

  ; STA (zp),Y - always 6 cycles
  lda #$88
  ldy #$05
  sta ($70),Y       ; expect [$0315]=$88
  lda #$99
  ldy #$20
  sta ($74),Y       ; expect [$0410]=$99 ; crosses a page
  lda #$aa
  ldy #$01
  sta ($ff),Y       ; expect [$0331]=$aa ; pointer at $ff wraps to $00
  lda #0
  lda ($ff),Y       ; expect A=$aa

  ; Read-modify-write abs,X - always 7 cycles
  lda #$fe
  sta $0400
  ldx #$01
  inc $03ff,X       ; expect [$0400]=$ff P=N ; crosses a page
  asl $03ff,X       ; expect [$0400]=$fe P=NC ; crosses a page

  ; Absolute indexes of $80 and up are unsigned
  lda #$c1
  sta $0390
  lda #$c2
  sta $0480
  ldx #$80
  lda $0310,X       ; expect A=$c1 ; no page cross
  ldx #$ff
  lda $0381,X       ; expect A=$c2 ; crosses a page
  ldy #$80
  lda $0310,Y       ; expect A=$c1 ; no page cross
  ldy #$ff
  lda $0381,Y       ; expect A=$c2 ; crosses a page
  ldx #$ff
  inc $0381,X       ; expect [$0480]=$c3 ; crosses a page
  lda #$00
  sta $0400
  ldx #$80
  dec $0380,X       ; expect [$0400]=$ff [$0300]=$7f ; no page cross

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
