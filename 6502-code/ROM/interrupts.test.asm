#include "./6502-code/ram_setup.asm"

; When NMI and IRQ are taken. irq_held and nmi_late cover overlapping ones.
; nmi@N, irq@N and irq_off@N drive the lines. An interrupt is taken if its line
; was low at the end of the instruction's second-to-last cycle.
; Timing reference - the NESDev wiki's CPU interrupts page

; 8000-fff9
start_program_ROM:
  ldx #$ff
  txs

  ; IRQ is ignored while I is set
  nop               ; expect irq@1 irq_off@2 P=NI
  ; NMI isn't
  nop               ; expect nmi@1 int=NMI

  cli
  ; Second-to-last cycle of a 2 cycle instruction
  nop               ; expect irq@1 irq_off@2 int=IRQ
  ; The last cycle is too late. IRQ is forgotten if it goes away
  nop               ; expect irq@2 irq_off@3
  nop
  ; and NMI is remembered until the next instruction
  nop               ; expect nmi@2
  nop               ; expect int=NMI

  ; Longer instructions ignore an IRQ that comes and goes in the middle
  lda $0200         ; expect irq@1 irq_off@3
  lda $0200         ; expect irq@3 irq_off@4 int=IRQ
  lda $0200         ; expect irq@4 irq_off@5
  lda $0200         ; expect nmi@1 int=NMI
  inc $0200         ; expect nmi@5 int=NMI [$0200]=$01
  inc $0200         ; expect nmi@6 [$0200]=$02
  nop               ; expect int=NMI

  ; Its own handler's RTI ignores an IRQ that's gone by its second-to-last
  ; cycle. (NOP takes cycles 1-2, the interrupt 3-9 and RTI 10-15.)
  nop               ; expect irq@1 irq_off@14 int=IRQ

  ; CLI takes effect one instruction late
  sei
  nop               ; expect irq@1
  cli
  nop               ; expect int=IRQ irq_off@3
  ; So does SEI. IRQ still gets in, and P is pushed with I set
  sei               ; expect irq@1 irq_off@3 int=IRQ P=I
  nop               ; expect P=I
  ; and PLP
  lda #$00
  pha
  plp               ; expect irq@1 P=-
  nop               ; expect irq_off@3 int=IRQ
  ; CLI then SEI lets one IRQ in, after the SEI
  sei
  nop               ; expect irq@1
  cli
  sei               ; expect irq_off@3 int=IRQ
  cli

  ; Branch not taken - as any 2 cycle instruction
  clc
  bcs trap          ; expect irq@1 irq_off@2 int=IRQ
  bcs trap          ; expect irq@2 irq_off@3
  ; Branch taken - 3 cycles, but still only the first one counts
  bcc branch_1      ; expect irq@1 irq_off@2 int=IRQ
  nop
branch_1:
  bcc branch_2      ; expect irq@2 irq_off@3
  nop
branch_2:
  bcc branch_3      ; expect nmi@2
  nop
branch_3:
  nop               ; expect int=NMI
  jmp cross_1

trap: jmp trap

bounds_1:
  .dsb $80f0 - bounds_1
  ; Branch to another page - 4 cycles, and the third counts too
cross_1:
  bcc cross_2       ; expect irq@1 irq_off@2 int=IRQ cycles=4
bounds_2:
  .dsb $8110 - bounds_2
cross_2:
  jmp cross_3
bounds_3:
  .dsb $81f0 - bounds_3
cross_3:
  bcc cross_4       ; expect irq@2 irq_off@3 cycles=4
bounds_4:
  .dsb $8210 - bounds_4
cross_4:
  jmp cross_5
bounds_5:
  .dsb $82f0 - bounds_5
cross_5:
  bcc cross_6       ; expect irq@3 irq_off@4 int=IRQ cycles=4
bounds_6:
  .dsb $8310 - bounds_6
cross_6:

  ; An NMI in the first 4 cycles of BRK takes over its vector, but B is still
  ; pushed set
  brk               ; expect nmi@1 PC=nmi_handler [$01fd]=$30 cycles=7
  .byte $00
  brk               ; expect nmi@4 PC=nmi_handler [$01fd]=$30
  .byte $00
  ; The same goes for an IRQ. This one's first cycle is NOP's third
  nop               ; expect irq@1 irq_off@2 nmi@6 int=NMI
  jmp trap

nmi_handler:
  rti

irq_handler:
  rti

end_program_ROM:
  .dsb    $fffa - end_program_ROM

; fffa-fffb
NMI_vector:
  .word nmi_handler
; fffc-fffd
RESET_vector:
  .word start_program_ROM
; fffe-ffff
IRQ_vector:
  .word irq_handler
