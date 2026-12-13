#include "./6502-code/ram_setup.asm"

; While RDY is low the CPU repeats a read cycle, but it finishes writes.
; stall@N pulls RDY low and resume@N lets it go. cycles= counts the stalled
; cycles too.

; 8000-fff9
start_program_ROM:
  cli
  ldx #$ff
  txs

  ; Stalled on the opcode fetch, and on the last cycle
  inx               ; expect stall@1 resume@4 cycles=5 X=$00
  inx               ; expect stall@2 resume@5 cycles=5 X=$01
  lda #$42          ; expect stall@2 resume@3 cycles=3 A=$42

  ; Writes aren't stalled
  sta $0200         ; expect stall@4 resume@5 cycles=4 [$0200]=$42
  sta $0201         ; expect stall@3 resume@5 cycles=6 [$0201]=$42
  ; so a read-modify-write does both of its writes first
  inc $0200         ; expect stall@5 resume@7 cycles=6 [$0200]=$43
  inc $0200         ; expect stall@4 resume@6 cycles=8 [$0200]=$44
  ; and the next read gets what's left of the stall
  inc $0200         ; expect stall@5 resume@9 cycles=6 [$0200]=$45
  inx               ; expect cycles=4 X=$02

  ; Instructions that count, add or move S along the way still do it once
  clc
  lda #$10
  ldy #$ff
  adc $0101,Y       ; expect stall@4 resume@6 cycles=7 A=$55 ; crosses a page
  pha               ; expect stall@1 resume@3 cycles=5 S=$fe [$01ff]=$55
  lda #$00
  pla               ; expect stall@3 resume@6 cycles=7 S=$ff A=$55
  jsr subroutine    ; expect stall@3 resume@5 cycles=8 S=$fd PC=subroutine
  jmp branches

subroutine:
  rts               ; expect stall@2 resume@7 cycles=11 S=$ff

branches:
  clc
  bcs trap          ; expect stall@2 resume@3 cycles=3
  bcc branch_1      ; expect stall@3 resume@5 cycles=5
  nop
branch_1:
  jmp cross_1

trap: jmp trap

bounds_1:
  .dsb $80f0 - bounds_1
cross_1:
  bcc cross_2       ; expect stall@3 resume@7 cycles=8 ; crosses a page
bounds_2:
  .dsb $8110 - bounds_2
cross_2:

  ; BRK and interrupts stall only outside their 3 writes
  brk               ; expect stall@3 resume@6 cycles=7 PC=irq_handler
  .byte $00
  brk               ; expect stall@5 resume@8 cycles=9 PC=irq_handler
  .byte $00
  nop               ; expect nmi@1 stall@3 resume@11 int=NMI

  ; The lines are still sampled during a stall. Here IRQ is low in what would
  ; have been the last cycle, which is now also the second-to-last
  lda $0200         ; expect stall@4 resume@5 irq@4 irq_off@5 int=IRQ cycles=5
  ; It still has to be low at the end of the stall
  lda $0200         ; expect stall@4 resume@6 irq@4 irq_off@5 cycles=6
  ; An NMI edge is remembered as usual
  lda $0200         ; expect stall@4 resume@8 nmi@5 int=NMI cycles=8

  ; Sprite DMA on the NES - $4014 stops the CPU for 513 cycles. It stalls the
  ; next opcode fetch, so an IRQ from then is taken after that instruction
  sta $4014         ; expect stall@5 resume@518 irq@10 cycles=4
  inx               ; expect cycles=515 X=$03 int=IRQ irq_off@516

  jmp trap

nmi_handler:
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
