#include "./6502-code/ram_setup.asm"

; Tests Branching instructions:
;  BCC, BCS, BEQ, BNE, BPL, BMI, BVC, BVS
; Flag instructions:
;  CLC, SEC, CLI, SEI, (CLD), (SED), CLV
; BIT absolute
; (BIT zero page, SED and CLD are in bit_decimal)

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I

  ; Branch cycles are spelled out so a wrong branch decision fails here.
  ; 2 = not taken, 3 = taken, 4 = taken across a page.

  ; Clearing a flag that's already clear leaves it clear
  clc               ; expect P=-
  cld               ; expect P=-
  cli               ; expect P=-
  clv               ; expect P=-

  ; Not taken. P is clear right now
  bcs error_zone    ; expect cycles=2
  beq error_zone    ; expect cycles=2
  bmi error_zone    ; expect cycles=2
  bvs error_zone    ; expect cycles=2

  sei               ; expect P=I
  sec               ; expect P=IC
  ; No direct set overflow/negative, so use bit
  bit nv_set        ; expect P=NVIZC
  ; Now all bits should be set
  bcc error_zone    ; expect cycles=2
  bne error_zone    ; expect cycles=2
  bpl error_zone    ; expect cycles=2
  bvc error_zone    ; expect cycles=2

  ; Taken
  bcs a0            ; expect cycles=3
a2: bvs a3          ; expect cycles=3
a1: bmi a2          ; expect cycles=3
a0: beq a1          ; expect cycles=3

a3:
  clc               ; expect P=NVIZ
  cli               ; expect P=NVZ
  clv               ; expect P=NZ
  lda #01           ; expect P=- ; Clears N/Z

bcc b0              ; expect cycles=3
b2: bvc finish_nopage_tests ; expect cycles=3
b1: bpl b2          ; expect cycles=3
b0: bne b1          ; expect cycles=3

finish_nopage_tests: 
  jmp start_page_cross_tests ; expect PC=$80a0

error_zone:
  brk

nv_set: .byte $c0

remote_pad:
  .dsb $80a0 - remote_pad

; Jump range is -128 to 127 inclusive
start_page_cross_tests:
  bcc c0            ; expect cycles=4
c1: bne c2          ; expect cycles=4
c3: bpl c4          ; expect cycles=4
c5: bvc c6          ; expect cycles=4
c7:
  ; Set flags again
  sei
  sec
  bit nv_set

bcs d0              ; expect cycles=4
d1: beq d2          ; expect cycles=4
d3: bmi d4          ; expect cycles=4
d5: bvs e0          ; expect cycles=4

; Backward targets, reached from page $81 below
e1: jmp e2
e3: jmp e4
e5: jmp e6

page_pad:
  .dsb $8100 - page_pad

c0: jmp c1
c2: jmp c3
c4: jmp c5
c6: jmp c7

d0: jmp d1
d2: jmp d3
d4: jmp d5

; Taken backward across a page, into $80. C, N and V are still set.
e0: bcs e1          ; expect cycles=4 PC=e1
e2: bmi e3          ; expect cycles=4 PC=e3
e4: bvs e5          ; expect cycles=4 PC=e5
e6: jmp trap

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
