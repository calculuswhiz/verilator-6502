#include "./6502-code/ram_setup.asm"
#include "./6502-code/unofficial_opcodes.asm"

; LAX and SAX in the addressing modes not in unofficial_imm.test.asm.
; Reference - https://www.oxyron.de/html/opcodes02.html
; LAX - A = X = M, flags N Z. SAX - M = A AND X, flags unchanged.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  clv

  ; LAX - A = X = M
  ldy #$04
  lda #$80
  sta $10
  lda #$5a
  ldx #$a5
  clc
  LAX_ZPY($0c)        ; expect A=$80 X=$80 P=N
  ldy #$f0
  lda #$00
  sta $11
  lda #$5a
  ldx #$a5
  sec
  LAX_ZPY($21)        ; expect A=$00 X=$00 P=ZC ; wraps
  lda #$7f
  sta $0382
  lda #$5a
  ldx #$a5
  clc
  LAX_ABS($0382)      ; expect A=$7f X=$7f P=-
  ldy #$80
  lda #$81
  sta $0393
  lda #$5a
  ldx #$a5
  sec
  LAX_ABY($0313)      ; expect A=$81 X=$81 P=NC
  ldy #$ff
  lda #$01
  sta $0594
  lda #$5a
  ldx #$a5
  clc
  LAX_ABY($0495)      ; expect A=$01 X=$01 P=- ; crosses a page
  lda #<$0695
  sta $80
  lda #>$0695
  sta $81
  lda #$fe
  sta $0695
  ldx #$06
  lda #$5a
  sec
  LAX_XID($7a)        ; expect A=$fe X=$fe P=NC
  lda #<$0696
  sta $82
  lda #>$0696
  sta $83
  lda #$00
  sta $0696
  ldx #$90
  lda #$5a
  clc
  LAX_XID($f2)        ; expect A=$00 X=$00 P=Z ; pointer address wraps
  lda #<$06a2
  sta $84
  lda #>$06a2
  sta $85
  ldy #$05
  lda #$40
  sta $06a7
  lda #$5a
  ldx #$a5
  sec
  LAX_IDY($84)        ; expect A=$40 X=$40 P=C
  lda #<$07e8
  sta $86
  lda #>$07e8
  sta $87
  ldy #$20
  lda #$c3
  sta $0808
  lda #$5a
  ldx #$a5
  clc
  LAX_IDY($86)        ; expect A=$c3 X=$c3 P=N ; crosses a page

  ; SAX - M = A AND X. Flags are left alone
  lda #$5a
  sta $12
  lda #$f0
  ldx #$3c
  sec
  SAX_ZPG($12)        ; expect [$12]=$30 A=$f0 X=$3c P=C
  ldy #$10
  lda #$5a
  sta $13
  lda #$ff
  ldx #$80
  clc
  SAX_ZPY($03)        ; expect [$13]=$80 A=$ff X=$80 P=N
  ldy #$f8
  lda #$5a
  sta $14
  lda #$0f
  ldx #$f0
  sec
  SAX_ZPY($1c)        ; expect [$14]=$00 A=$0f X=$f0 P=NC ; wraps
  lda #$5a
  sta $03c3
  lda #$81
  ldx #$c3
  clc
  SAX_ABS($03c3)      ; expect [$03c3]=$81 A=$81 X=$c3 P=N
  lda #<$06c4
  sta $88
  lda #>$06c4
  sta $89
  lda #$5a
  sta $06c4
  lda #$aa
  ldx #$08
  sec
  SAX_XID($80)        ; expect [$06c4]=$08 A=$aa X=$08 P=C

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
