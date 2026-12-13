#include "./6502-code/ram_setup.asm"
#include "./6502-code/unofficial_opcodes.asm"

; Unofficial read-modify-write opcodes in every addressing mode.
; Reference - https://www.oxyron.de/html/opcodes02.html
; Each writes the modified value back to memory, then combines it with A.
; They never take an extra cycle for a page cross; (zp),Y always takes 8.
; Indexes of $80 and up are unsigned.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  clv

  ; SLO - M = M ASL 1, then A = A OR M
  lda #$01
  sta $10
  lda #$00
  sec
  SLO_ZPG($10)        ; expect A=$02 P=- [$10]=$02
  ldx #$05
  lda #$80
  sta $11
  lda #$00
  clc
  SLO_ZPX($0c)        ; expect A=$00 P=ZC [$11]=$00
  ldx #$c0
  lda #$40
  sta $12
  lda #$01
  sec
  SLO_ZPX($52)        ; expect A=$81 P=N [$12]=$80 ; wraps
  lda #$c1
  sta $0300
  lda #$0c
  clc
  SLO_ABS($0300)      ; expect A=$8e P=NC [$0300]=$82
  ldx #$80
  lda #$24
  sta $0390
  lda #$10
  sec
  SLO_ABX($0310)      ; expect A=$58 P=- [$0390]=$48
  ldx #$ff
  lda #$ff
  sta $0510
  lda #$00
  clc
  SLO_ABX($0411)      ; expect A=$fe P=NC [$0510]=$fe ; crosses a page
  ldy #$90
  lda #$00
  sta $0391
  lda #$00
  sec
  SLO_ABY($0301)      ; expect A=$00 P=Z [$0391]=$00
  ldy #$f0
  lda #$81
  sta $0511
  lda #$40
  clc
  SLO_ABY($0421)      ; expect A=$42 P=C [$0511]=$02 ; crosses a page
  lda #<$0600
  sta $80
  lda #>$0600
  sta $81
  ldx #$04
  lda #$08
  sta $0600
  lda #$80
  sec
  SLO_XID($7c)        ; expect A=$90 P=N [$0600]=$10
  lda #<$06f0
  sta $82
  lda #>$06f0
  sta $83
  ldy #$20
  lda #$7f
  sta $0710
  lda #$01
  clc
  SLO_IDY($82)        ; expect A=$ff P=N [$0710]=$fe ; crosses a page
  lda #<$063b
  sta $84
  lda #>$063b
  sta $85
  ldy #$05
  lda #$22
  sta $0640
  lda #$00
  sec
  SLO_IDY($84)        ; expect A=$44 P=- [$0640]=$44

  ; RLA - M = M ROL 1, then A = A AND M
  lda #$80
  sta $13
  lda #$ff
  sec
  RLA_ZPG($13)        ; expect A=$01 P=C [$13]=$01
  ldx #$05
  lda #$80
  sta $14
  lda #$ff
  clc
  RLA_ZPX($0f)        ; expect A=$00 P=ZC [$14]=$00
  ldx #$c0
  lda #$40
  sta $15
  lda #$ff
  clc
  RLA_ZPX($55)        ; expect A=$80 P=N [$15]=$80 ; wraps
  lda #$c0
  sta $0301
  lda #$81
  sec
  RLA_ABS($0301)      ; expect A=$81 P=NC [$0301]=$81
  ldx #$80
  lda #$0f
  sta $0392
  lda #$f0
  sec
  RLA_ABX($0312)      ; expect A=$10 P=- [$0392]=$1f
  ldx #$ff
  lda #$55
  sta $0512
  lda #$aa
  clc
  RLA_ABX($0413)      ; expect A=$aa P=N [$0512]=$aa ; crosses a page
  ldy #$90
  lda #$ff
  sta $0393
  lda #$ff
  sec
  RLA_ABY($0303)      ; expect A=$ff P=NC [$0393]=$ff
  ldy #$f0
  lda #$7f
  sta $0513
  lda #$0f
  clc
  RLA_ABY($0423)      ; expect A=$0e P=- [$0513]=$fe ; crosses a page
  lda #<$0601
  sta $86
  lda #>$0601
  sta $87
  ldx #$04
  lda #$01
  sta $0601
  lda #$03
  sec
  RLA_XID($82)        ; expect A=$03 P=- [$0601]=$03
  lda #<$063c
  sta $88
  lda #>$063c
  sta $89
  ldy #$05
  lda #$aa
  sta $0641
  lda #$55
  clc
  RLA_IDY($88)        ; expect A=$54 P=C [$0641]=$54
  lda #<$06f1
  sta $8a
  lda #>$06f1
  sta $8b
  ldy #$20
  lda #$a1
  sta $0711
  lda #$ff
  sec
  RLA_IDY($8a)        ; expect A=$43 P=C [$0711]=$43 ; crosses a page

  ; SRE - M = M LSR 1, then A = A EOR M
  lda #$01
  sta $16
  lda #$00
  sec
  SRE_ZPG($16)        ; expect A=$00 P=ZC [$16]=$00
  ldx #$05
  lda #$03
  sta $17
  lda #$01
  clc
  SRE_ZPX($12)        ; expect A=$00 P=ZC [$17]=$01
  ldx #$c0
  lda #$02
  sta $18
  lda #$81
  sec
  SRE_ZPX($58)        ; expect A=$80 P=N [$18]=$01 ; wraps
  lda #$ff
  sta $0302
  lda #$7f
  clc
  SRE_ABS($0302)      ; expect A=$00 P=ZC [$0302]=$7f
  ldx #$80
  lda #$80
  sta $0394
  lda #$40
  sec
  SRE_ABX($0314)      ; expect A=$00 P=Z [$0394]=$40
  ldx #$ff
  lda #$00
  sta $0514
  lda #$00
  clc
  SRE_ABX($0415)      ; expect A=$00 P=Z [$0514]=$00 ; crosses a page
  ldy #$90
  lda #$aa
  sta $0395
  lda #$d5
  sec
  SRE_ABY($0305)      ; expect A=$80 P=N [$0395]=$55
  ldy #$f0
  lda #$55
  sta $0515
  lda #$00
  clc
  SRE_ABY($0425)      ; expect A=$2a P=C [$0515]=$2a ; crosses a page
  lda #<$0602
  sta $8c
  lda #>$0602
  sta $8d
  ldx #$04
  lda #$10
  sta $0602
  lda #$88
  sec
  SRE_XID($88)        ; expect A=$80 P=N [$0602]=$08
  lda #<$06f2
  sta $8e
  lda #>$06f2
  sta $8f
  ldy #$20
  lda #$fe
  sta $0712
  lda #$80
  clc
  SRE_IDY($8e)        ; expect A=$ff P=N [$0712]=$7f ; crosses a page
  lda #<$063d
  sta $90
  lda #>$063d
  sta $91
  ldy #$05
  lda #$22
  sta $0642
  lda #$00
  sec
  SRE_IDY($90)        ; expect A=$11 P=- [$0642]=$11

  ; RRA - M = M ROR 1, then A = A ADC M (using the carry out of the ROR)
  lda #$02
  sta $19
  lda #$01
  clc
  RRA_ZPG($19)        ; expect A=$02 P=- [$19]=$01
  ldx #$05
  lda #$01
  sta $1a
  lda #$00
  sec
  RRA_ZPX($15)        ; expect A=$81 P=N [$1a]=$80
  ldx #$c0
  lda #$00
  sta $1b
  lda #$7f
  sec
  RRA_ZPX($5b)        ; expect A=$ff P=N [$1b]=$80 ; wraps
  lda #$fe
  sta $0303
  lda #$80
  clc
  RRA_ABS($0303)      ; expect A=$ff P=N [$0303]=$7f
  ldx #$80
  lda #$03
  sta $0396
  lda #$ff
  clc
  RRA_ABX($0316)      ; expect A=$01 P=C [$0396]=$01
  ldx #$ff
  lda #$01
  sta $0516
  lda #$ff
  clc
  RRA_ABX($0417)      ; expect A=$00 P=ZC [$0516]=$00 ; crosses a page
  ldy #$90
  lda #$00
  sta $0397
  lda #$80
  sec
  RRA_ABY($0307)      ; expect A=$00 P=VZC [$0397]=$80
  ldy #$f0
  lda #$a0
  sta $0517
  lda #$10
  sec
  RRA_ABY($0427)      ; expect A=$e0 P=N [$0517]=$d0 ; crosses a page
  lda #<$0603
  sta $92
  lda #>$0603
  sta $93
  ldx #$04
  lda #$81
  sta $0603
  lda #$7f
  sec
  RRA_XID($8e)        ; expect A=$40 P=C [$0603]=$c0
  lda #<$063e
  sta $94
  lda #>$063e
  sta $95
  ldy #$05
  lda #$10
  sta $0643
  lda #$00
  clc
  RRA_IDY($94)        ; expect A=$08 P=- [$0643]=$08
  lda #<$06f3
  sta $96
  lda #>$06f3
  sta $97
  ldy #$20
  lda #$23
  sta $0713
  lda #$01
  clc
  RRA_IDY($96)        ; expect A=$13 P=- [$0713]=$11 ; crosses a page

  ; DCP - M = M - 1, then CMP A with M
  lda #$11
  sta $1c
  lda #$10
  clc
  DCP_ZPG($1c)        ; expect A=$10 P=ZC [$1c]=$10
  ldx #$05
  lda #$11
  sta $1d
  lda #$0f
  sec
  DCP_ZPX($18)        ; expect A=$0f P=N [$1d]=$10
  ldx #$c0
  lda #$01
  sta $1e
  lda #$00
  clc
  DCP_ZPX($5e)        ; expect A=$00 P=ZC [$1e]=$00 ; wraps
  lda #$00
  sta $0304
  lda #$00
  sec
  DCP_ABS($0304)      ; expect A=$00 P=- [$0304]=$ff
  ldx #$80
  lda #$81
  sta $0398
  lda #$80
  clc
  DCP_ABX($0318)      ; expect A=$80 P=ZC [$0398]=$80
  ldx #$ff
  lda #$80
  sta $0518
  lda #$ff
  clc
  DCP_ABX($0419)      ; expect A=$ff P=NC [$0518]=$7f ; crosses a page
  ldy #$90
  lda #$10
  sta $0399
  lda #$20
  sec
  DCP_ABY($0309)      ; expect A=$20 P=C [$0399]=$0f
  ldy #$f0
  lda #$40
  sta $0519
  lda #$3f
  sec
  DCP_ABY($0429)      ; expect A=$3f P=ZC [$0519]=$3f ; crosses a page
  lda #<$0604
  sta $98
  lda #>$0604
  sta $99
  ldx #$04
  lda #$02
  sta $0604
  lda #$80
  clc
  DCP_XID($94)        ; expect A=$80 P=C [$0604]=$01
  lda #<$06f4
  sta $9a
  lda #>$06f4
  sta $9b
  ldy #$20
  lda #$ff
  sta $0714
  lda #$fe
  clc
  DCP_IDY($9a)        ; expect A=$fe P=ZC [$0714]=$fe ; crosses a page
  lda #<$063f
  sta $9c
  lda #>$063f
  sta $9d
  ldy #$05
  lda #$32
  sta $0644
  lda #$10
  clc
  DCP_IDY($9c)        ; expect A=$10 P=N [$0644]=$31

  ; ISC - M = M + 1, then A = A SBC M
  lda #$02
  sta $1f
  lda #$05
  sec
  ISC_ZPG($1f)        ; expect A=$02 P=C [$1f]=$03
  ldx #$05
  lda #$ff
  sta $20
  lda #$05
  sec
  ISC_ZPX($1b)        ; expect A=$05 P=C [$20]=$00
  ldx #$c0
  lda #$04
  sta $21
  lda #$05
  sec
  ISC_ZPX($61)        ; expect A=$00 P=ZC [$21]=$05 ; wraps
  lda #$05
  sta $0305
  lda #$05
  sec
  ISC_ABS($0305)      ; expect A=$ff P=N [$0305]=$06
  ldx #$80
  lda #$00
  sta $039a
  lda #$80
  sec
  ISC_ABX($031a)      ; expect A=$7f P=VC [$039a]=$01
  ldx #$ff
  lda #$7e
  sta $051a
  lda #$00
  sec
  ISC_ABX($041b)      ; expect A=$81 P=N [$051a]=$7f ; crosses a page
  ldy #$90
  lda #$0f
  sta $039b
  lda #$10
  clc
  ISC_ABY($030b)      ; expect A=$ff P=N [$039b]=$10
  ldy #$f0
  lda #$fe
  sta $051b
  lda #$7f
  sec
  ISC_ABY($042b)      ; expect A=$80 P=NV [$051b]=$ff ; crosses a page
  lda #<$0605
  sta $9e
  lda #>$0605
  sta $9f
  ldx #$04
  lda #$30
  sta $0605
  lda #$10
  clc
  ISC_XID($9a)        ; expect A=$de P=N [$0605]=$31
  lda #<$0640
  sta $a0
  lda #>$0640
  sta $a1
  ldy #$05
  lda #$01
  sta $0645
  lda #$02
  sec
  ISC_IDY($a0)        ; expect A=$00 P=ZC [$0645]=$02
  lda #<$06f5
  sta $a2
  lda #>$06f5
  sta $a3
  ldy #$20
  lda #$23
  sta $0715
  lda #$05
  sec
  ISC_IDY($a2)        ; expect A=$e1 P=N [$0715]=$24 ; crosses a page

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
