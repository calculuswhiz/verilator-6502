#include "./6502-code/ram_setup.asm"

; An IRQ line that stays low interrupts again after every RTI, until whatever
; pulls it low is dealt with. NMI goes first if both are waiting.

count = $10

; 8000-fff9
start_program_ROM:
  lda #$00
  sta count
  cli

  nop               ; expect nmi@1 irq@1 int=NMI
  ; Only reached once the line is high again
  lda count         ; expect A=$03

trap: jmp trap

nmi_handler:
  rti               ; expect int=IRQ

irq_handler:
  inc count
  lda count
  cmp #$03
  beq release
  rti               ; expect int=IRQ
release:
  nop               ; expect irq_off@1
  rti               ; expect P=Z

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
