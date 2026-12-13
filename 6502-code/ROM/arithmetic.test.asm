; Not including the ram_setup because I don't want to spend cycles on setting
; up the zero-page
*=$0000
; 00-ff
zero_page:
adc_zp_args:
  .byte $01
  .byte $ff
  .byte $01
  .byte $01
  .byte $7e
sbc_zp_args:
  .byte $7f
  .byte $01

zp_zero:
  .byte $00 ; Address = 0x7

; 100-1ff
stack:
  .dsb    $200 - stack

; 0200-3fff
program_RAM:
adc_abs_args:
  .byte $01
  .byte $ff
  .byte $01
  .byte $01
  .byte $7e
sbc_abs_args:
  .byte $7f
  .byte $01
abs_zero:
  .byte $00  ; $0207
  .dsb    $4000 - program_RAM

; 4000-7fff
start_mmio:
end_mmio:
  .dsb    $8000 - end_mmio

; Test ADC 	SBC 	INC 	DEC
; Indirect tests are in a separate file

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  ; Immediate. Only adc/sbc have immediate modes

  adc #$00               ; expect A=$00 P=Z
  adc #$ff               ; expect A=$ff P=N
  adc #$01               ; expect A=$00 P=ZC
  adc #$01               ; expect A=$02 ; +1 more because C is set
  adc #$7e               ; expect A=$80 P=NV

  sbc #$7f               ; expect A=$00 P=VZC ; -1 because C is clear
  sbc #$01               ; expect A=$ff P=N ; C clear, borrow required

  ; Zero-page
  adc adc_zp_args + 0    ; expect A=$00 P=ZC
  clc                    ; expect A=$00 P=Z
  adc adc_zp_args + 1    ; expect A=$ff P=N
  adc adc_zp_args + 2    ; expect A=$00 P=ZC
  adc adc_zp_args + 3
  adc adc_zp_args + 4    ; expect A=$80 P=NV

  sbc sbc_zp_args + 0    ; expect A=$00 P=VZC
  sbc sbc_zp_args + 1    ; expect A=$ff P=N

  inc adc_zp_args + 1    ; expect [$01]=$00 P=Z
  dec adc_zp_args + 1    ; expect [$01]=$ff P=N
  dec zp_zero            ; expect [$07]=$ff P=N
  inc zp_zero            ; expect [$07]=$00 P=Z

  ; ZP, X
  ldx #$00 ; Make sure X is 0 before going in
  lda #$01 ; Clear Z

  adc $1,X               ; expect A=$00 P=ZC
  clc
  inx
  adc $0,X               ; expect A=$ff P=N
  adc $1,X               ; expect A=$00 P=ZC
  adc $2,X 
  adc $3,X               ; expect A=$80 P=NV

  sbc sbc_zp_args - 1,X  ; expect A=$00 P=VZC
  sbc sbc_zp_args + 0,X  ; expect A=$ff P=N

  inc adc_zp_args, X     ; expect [$01]=$00 P=Z
  dec adc_zp_args, X     ; expect [$01]=$ff P=N
  dec zp_zero - 1, X     ; expect [$07]=$ff P=N
  inc zp_zero - 1, X     ; expect [$07]=$00 P=Z

  ; Absolute
  lda #$01 ; Clear Z

  adc adc_abs_args + 1   ; expect A=$00 P=ZC
  clc
  adc adc_abs_args + 1   ; expect A=$ff P=N
  adc adc_abs_args + 2   ; expect A=$00 P=ZC
  adc adc_abs_args + 3
  adc adc_abs_args + 4   ; expect A=$80 P=NV

  sbc sbc_abs_args + 0   ; expect A=$00 P=VZC
  sbc sbc_abs_args + 1   ; expect A=$ff P=N

  inc adc_abs_args + 1   ; expect [$0201]=$00 P=Z
  dec adc_abs_args + 1   ; expect [$0201]=$ff P=N
  dec abs_zero           ; expect [$0207]=$ff P=N
  inc abs_zero           ; expect [$0207]=$00 P=Z

  ; Absolute, X
  ldx #$00 ; Make sure X is 0 before going in
  lda #$01 ; Clear Z

  adc adc_abs_args + 1,X ; expect A=$00 P=ZC
  clc
  inx
  adc adc_abs_args + 0,X ; expect A=$ff P=N
  adc adc_abs_args + 1,X ; expect A=$00 P=ZC
  adc adc_abs_args + 2,X 
  adc adc_abs_args + 3,X ; expect A=$80 P=NV

  sbc sbc_abs_args - 1,X ; expect A=$00 P=VZC
  sbc sbc_abs_args + 0,X ; expect A=$ff P=N

  inc adc_abs_args, X    ; expect [$0201]=$00 P=Z
  dec adc_abs_args, X    ; expect [$0201]=$ff P=N
  dec abs_zero - 1, X    ; expect [$0207]=$ff P=N
  inc abs_zero - 1, X    ; expect [$0207]=$00 P=Z

  ; Page cross
  adc adc_abs_args - 1, X ; expect A=$00 ; crosses a page
  sbc adc_abs_args - 1, X ; expect A=$ff ; crosses a page

  ; Absolute, Y
  ldy #$00 ; Make sure Y is 0 before going in
  lda #$01 ; Clear Z

  adc adc_abs_args + 1,Y ; expect A=$00 P=ZC
  clc
  iny
  adc adc_abs_args + 0,Y ; expect A=$ff P=N
  adc adc_abs_args + 1,Y ; expect A=$00 P=ZC
  adc adc_abs_args + 2,Y 
  adc adc_abs_args + 3,Y ; expect A=$80 P=NV

  sbc sbc_abs_args - 1,Y ; expect P=VZC
  sbc sbc_abs_args + 0,Y ; expect A=$ff P=N

  ; Page cross
  adc adc_abs_args - 1,Y ; expect A=$00 ; crosses a page
  sbc adc_abs_args - 1,Y ; expect A=$ff ; crosses a page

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
