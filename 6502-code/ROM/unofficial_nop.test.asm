#include "./6502-code/ram_setup.asm"
#include "./6502-code/unofficial_opcodes.asm"

; Unofficial NOPs. They read their operand the way their addressing mode
; suggests, change no register, flag or memory, and take the table's cycles
; (abs,X adds one on a page cross).
;
; Every operand byte is $e8 (INX). A NOP that didn't skip its operand would run
; INX and change X.

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  ; A=$5a X=$01 Y=$a5 S=$ff, and every flag but Z set
  ldx #$ff
  txs
  ldx #$01
  ldy #$a5
  lda #$c0
  sta $e8
  sta $e9
  lda #$5a
  bit $e8           ; expect P=NV
  sec
  sed
  sei               ; expect P=NVDIC

  ; Implied - 2 cycles
  NOP_IMPa          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMPb          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMPc          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMPd          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMPe          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMPf          ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC

  ; Immediate - 2 cycles
  NOP_IMMa($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMMb($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMMc($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMMd($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_IMMe($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC

  ; Zero page - 3 cycles
  NOP_ZPGa($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPGb($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPGc($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC

  ; Zero page,X - 4 cycles
  NOP_ZPXa($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPXb($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPXc($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPXd($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPXe($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ZPXf($e8)     ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC

  ; Absolute - 4 cycles
  NOP_ABS($e8e8)    ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC

  ; Absolute,X - 4 cycles, 5 across a page
  NOP_ABXa($e8e8)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ABXb($e8e8)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ABXc($e8e8)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC
  NOP_ABXd($e8ff)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC ; crosses a page
  NOP_ABXe($e8ff)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC ; crosses a page
  NOP_ABXf($e8ff)   ; expect A=$5a X=$01 Y=$a5 S=$ff P=NVDIC ; crosses a page

  ; The memory they read is untouched
  nop               ; expect [$e8]=$c0 [$e9]=$c0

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
