*=$0000
; 00-ff
zero_page:
  .byte $00
zp_ff:
  .byte $ff
zp_x_args:
  .byte $77 ; Garbage
  .byte $ff
  .byte $00

x_ptr_00:
  .word ram_00
x_ptr_ff:
  .word ram_ff

y_ptr_00_minus_1:
  .word ram_00 - 1
y_ptr_ff_minus_1:
  .word ram_ff - 1

y_ptr_00_minus_3:
  .word ram_00 - 3
y_ptr_ff_minus_3:
  .word ram_ff - 3

  .dsb    $100

; 100-1ff
stack:
  .dsb    $200 - stack

; 0200-3fff
program_RAM:
  .byte $77
ram_ff:
  .byte $ff
ram_00:
  .byte $00
  
  .dsb    $4000 - program_RAM

; 4000-7fff
start_mmio:
end_mmio:
  .dsb    $8000 - end_mmio

; 8000-fff9
; Test AND, ORA, EOR. BIT covered in flags/branch test

start_program_ROM:
  cli               ; Reset sets I
  ; Immediate

  lda #$ff ; Set N
  ldx #$00 ; Clear N
  and #$ff               ; expect A=$ff P=N
  and #$00               ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora #$00               ; expect A=$00 P=Z
  ora #$ff               ; expect A=$ff P=N

  eor #$ff               ; expect A=$00 P=Z
  eor #$ff               ; expect A=$ff P=N

  ; A is now $ff

  ; ZP

  ldx #$00 ; Clear N
  and zp_ff              ; expect A=$ff P=N
  and $00                ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora $00                ; expect A=$00 P=Z
  ora zp_ff              ; expect A=$ff P=N

  eor zp_ff              ; expect A=$00 P=Z
  eor zp_ff              ; expect A=$ff P=N

  ; ZP,X
  
  ldx #$01 ; Clear N, Z
  and zp_x_args,X        ; expect A=$ff P=N
  and zp_x_args + 1,X    ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora zp_x_args + 1,X    ; expect A=$00 P=Z
  ora zp_x_args,X        ; expect A=$ff P=N

  eor zp_x_args,X        ; expect A=$00 P=Z
  eor zp_x_args,X        ; expect A=$ff P=N

  ; Absolute

  ldx #$00 ; Clear N
  and ram_ff             ; expect A=$ff P=N
  and ram_00             ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora ram_00             ; expect A=$00 P=Z
  ora ram_ff             ; expect A=$ff P=N

  eor ram_ff             ; expect A=$00 P=Z
  eor ram_ff             ; expect A=$ff P=N

  ; Absolute,X

  ldx #$01 ; Clear N, Z
  and ram_ff - 1,X       ; expect A=$ff P=N
  and ram_00 - 1,X       ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora ram_00 - 1,X       ; expect A=$00 P=Z
  ora ram_ff - 1,X       ; expect A=$ff P=N

  eor ram_ff - 1,X       ; expect A=$00 P=Z
  eor ram_ff - 1,X       ; expect A=$ff P=N

  ; Page crossings
  ldx #$03
  and ram_00 - 3,X       ; expect A=$00 ; crosses a page
  ora ram_ff - 3,X       ; expect A=$ff ; crosses a page
  eor ram_ff - 3,X       ; expect A=$00 ; crosses a page

  ; Absolute,Y

  lda #$ff ; Reset to $ff
  ldy #$01 ; Clear N, Z
  and ram_ff - 1,Y       ; expect A=$ff P=N
  and ram_00 - 1,Y       ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldy #$01 ; Clear Z
  ora ram_00 - 1,Y       ; expect A=$00 P=Z
  ora ram_ff - 1,Y       ; expect A=$ff P=N

  eor ram_ff - 1,Y       ; expect A=$00 P=Z
  eor ram_ff - 1,Y       ; expect A=$ff P=N

  ; Page crossings
  ldy #$03
  and ram_00 - 3,Y       ; expect A=$00 ; crosses a page
  ora ram_ff - 3,Y       ; expect A=$ff ; crosses a page
  eor ram_ff - 3,Y       ; expect A=$00 ; crosses a page

  ; (Indirect, X)

  lda #$ff ; Reset to $ff
  ldx #$01 ; Clear N, Z
  and (x_ptr_ff - 1,X)   ; expect A=$ff P=N
  and (x_ptr_00 - 1,X)   ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldx #$01 ; Clear Z
  ora (x_ptr_00 - 1,X)   ; expect A=$00 P=Z
  ora (x_ptr_ff - 1,X)   ; expect A=$ff P=N

  eor (x_ptr_ff - 1,X)   ; expect A=$00 P=Z
  eor (x_ptr_ff - 1,X)   ; expect A=$ff P=N

  ; (Indirect), Y

  lda #$ff ; Reset to $ff
  ldy #$01
  and (y_ptr_ff_minus_1),Y ; expect A=$ff P=N
  and (y_ptr_00_minus_1),Y ; expect A=$00 P=Z

  lda #$00 ; Set Z
  ldy #$01 ; Clear Z
  ora (y_ptr_00_minus_1),Y ; expect A=$00 P=Z
  ora (y_ptr_ff_minus_1),Y ; expect A=$ff P=N

  eor (y_ptr_ff_minus_1),Y ; expect A=$00 P=Z
  eor (y_ptr_ff_minus_1),Y ; expect A=$ff P=N

  ; Page crossings
  ldy #$03
  and (y_ptr_00_minus_3),Y ; expect A=$00 ; crosses a page
  ora (y_ptr_ff_minus_3),Y ; expect A=$ff ; crosses a page
  eor (y_ptr_ff_minus_3),Y ; expect A=$00 ; crosses a page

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