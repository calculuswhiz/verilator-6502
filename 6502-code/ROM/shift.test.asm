*=$0000
; 00-ff
zero_page:
  .byte %01000000
  .byte %1
  .byte %01000000
  .byte %1
zp_idx_args:
  .byte $ff ; Dummy
  .byte %01000000
  .byte %1
  .byte %01000000
  .byte %1

  .dsb    $100

; 100-1ff
stack:
  .dsb    $200 - stack

; 0200-3fff
program_RAM:
  .byte %01000000
  .byte %1
  .byte %01000000
  .byte %1
abs_idx_args:
  .byte $ff ; Dummy
  .byte %01000000
  .byte %1
  .byte %01000000
  .byte %1

  .dsb    $4000 - program_RAM

; 4000-7fff
start_mmio:
end_mmio:
  .dsb    $8000 - end_mmio

; 8000-fff9
; Test ASL, LSR, ROL, ROR

start_program_ROM:
  cli               ; Reset sets I
  ; Accumulator
  lda #%01000000
  asl                    ; expect A=$80 P=N
  asl                    ; expect A=$00 P=ZC

  lda #$01
  lsr                    ; expect A=$00 P=ZC

  clc
  lda #%01000000
  rol                    ; expect A=$80 P=N
  rol                    ; expect A=$00 P=ZC
  rol                    ; expect A=$01 P=- ; Back in register

  lda #$01
  ror                    ; expect A=$00 P=ZC
  ror                    ; expect A=$80 P=N

  ; ZP
  clc
  asl 0                  ; expect [$00]=$80 P=N
  asl 0                  ; expect [$00]=$00 P=ZC

  lsr 1                  ; expect [$01]=$00 P=ZC
  
  clc
  rol 2                  ; expect [$02]=$80 P=N
  rol 2                  ; expect [$02]=$00 P=ZC
  rol 2                  ; expect [$02]=$01 P=-

  ror 3                  ; expect [$03]=$00 P=ZC
  ror 3                  ; expect [$03]=$80 P=N

  ; ZP,X
  clc
  inx
  asl zp_idx_args,X      ; expect [$05]=$80 P=N
  asl zp_idx_args,X      ; expect [$05]=$00 P=ZC

  lsr zp_idx_args + 1,X  ; expect [$06]=$00 P=ZC
  
  clc
  rol zp_idx_args + 2,X  ; expect [$07]=$80 P=N
  rol zp_idx_args + 2,X  ; expect [$07]=$00 P=ZC
  rol zp_idx_args + 2,X  ; expect [$07]=$01 P=-

  ror zp_idx_args + 3,X  ; expect [$08]=$00 P=ZC
  ror zp_idx_args + 3,X  ; expect [$08]=$80 P=N

  ; Absolute
  clc
  asl program_RAM        ; expect [$0200]=$80 P=N
  asl program_RAM        ; expect [$0200]=$00 P=ZC

  lsr program_RAM + 1    ; expect [$0201]=$00 P=ZC
  
  clc
  rol program_RAM + 2    ; expect [$0202]=$80 P=N
  rol program_RAM + 2    ; expect [$0202]=$00 P=ZC
  rol program_RAM + 2    ; expect [$0202]=$01 P=-

  ror program_RAM + 3    ; expect [$0203]=$00 P=ZC
  ror program_RAM + 3    ; expect [$0203]=$80 P=N

  ; Absolute,X
  clc
  asl abs_idx_args,X     ; expect [$0205]=$80 P=N
  asl abs_idx_args,X     ; expect [$0205]=$00 P=ZC

  lsr abs_idx_args + 1,X ; expect [$0206]=$00 P=ZC
  
  clc
  rol abs_idx_args + 2,X ; expect [$0207]=$80 P=N
  rol abs_idx_args + 2,X ; expect [$0207]=$00 P=ZC
  rol abs_idx_args + 2,X ; expect [$0207]=$01 P=-

  ror abs_idx_args + 3,X ; expect [$0208]=$00 P=ZC
  ror abs_idx_args + 3,X ; expect [$0208]=$80 P=N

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