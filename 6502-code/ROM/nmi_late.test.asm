#include "./6502-code/ram_setup.asm"

; An NMI after the fourth cycle of a BRK or IRQ is too late to take over its
; vector, and waits until the handler's first instruction is done.

; 8000-fff9
start_program_ROM:
  cli
  brk               ; expect nmi@5 PC=irq_handler
  .byte $00
  brk               ; expect nmi@7 PC=irq_handler
  .byte $00
  ; The IRQ's first cycle is NOP's third
  nop               ; expect irq@1 irq_off@2 nmi@7 int=IRQ
  nop               ; expect irq@1 irq_off@2 nmi@9 int=IRQ

trap: jmp trap

nmi_handler:
  rti               ; expect P=I

irq_handler:
  nop               ; expect int=NMI
  rti               ; expect P=-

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
