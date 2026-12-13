#include "./6502-code/ram_setup.asm"
#include "./6502-code/unofficial_opcodes.asm"

; Unofficial immediate opcodes, and LAX zero page.
; Reference: https://www.oxyron.de/html/opcodes02.html
; Not covered - XAA (not supported) and LAX #imm (unstable on real chips).

; 8000-fff9
start_program_ROM:
  cli               ; Reset sets I
  clv

  ; ANC - A = A AND imm, then C = bit 7 (two opcodes, $0b and $2b)
  lda #$ff
  clc
  ANC_IMMa($80)     ; expect A=$80 P=NC
  lda #$ff
  clc
  ANC_IMMb($80)     ; expect A=$80 P=NC
  lda #$f0
  sec
  ANC_IMMa($0f)     ; expect A=$00 P=Z
  lda #$7f
  sec
  ANC_IMMb($41)     ; expect A=$41 P=-

  ; ALR - A = (A AND imm) >> 1
  lda #$ff
  clc
  ALR_IMM($03)      ; expect A=$01 P=C
  lda #$81
  clc
  ALR_IMM($ff)      ; expect A=$40 P=C
  lda #$01
  clc
  ALR_IMM($01)      ; expect A=$00 P=ZC
  lda #$fe
  sec
  ALR_IMM($f0)      ; expect A=$78 P=-

  ; ARR - A = (A AND imm) ROR 1, then C = bit 6 and V = bit 6 XOR bit 5
  lda #$ff
  sec
  ARR_IMM($ff)      ; expect A=$ff P=NC
  lda #$ff
  clc
  ARR_IMM($ff)      ; expect A=$7f P=C
  lda #$40
  clc
  ARR_IMM($ff)      ; expect A=$20 P=V
  lda #$80
  clc
  ARR_IMM($ff)      ; expect A=$40 P=VC
  lda #$01
  clc
  ARR_IMM($01)      ; expect A=$00 P=Z
  lda #$c0
  sec
  ARR_IMM($c0)      ; expect A=$e0 P=NC

  ; AXS - X = (A AND X) - imm, without borrow in. Flags as CMP, V unchanged
  clv
  lda #$ff
  ldx #$0f
  clc
  AXS_IMM($01)      ; expect X=$0e A=$ff P=C
  lda #$f0
  ldx #$3c
  clc
  AXS_IMM($30)      ; expect X=$00 A=$f0 P=ZC
  lda #$0f
  ldx #$ff
  sec
  AXS_IMM($10)      ; expect X=$ff A=$0f P=N
  lda #$ff
  ldx #$80
  clc
  AXS_IMM($00)      ; expect X=$80 A=$ff P=NC

  ; SBC #imm, unofficial $eb copy
  lda #$05
  sec
  SBC_IMM_U($03)    ; expect A=$02 P=C
  lda #$05
  sec
  SBC_IMM_U($05)    ; expect A=$00 P=ZC
  lda #$00
  sec
  SBC_IMM_U($01)    ; expect A=$ff P=N
  lda #$80
  sec
  SBC_IMM_U($01)    ; expect A=$7f P=VC
  lda #$05
  clc
  SBC_IMM_U($03)    ; expect A=$01 P=C

  ; LAX zp - A = X = M
  lda #$80
  sta $10
  lda #$00
  sta $11
  lda #$7f
  sta $12
  lda #$55
  ldx #$aa
  clc
  LAX_ZPG($10)      ; expect A=$80 X=$80 P=N
  lda #$55
  ldx #$aa
  clc
  LAX_ZPG($11)      ; expect A=$00 X=$00 P=Z
  lda #$55
  ldx #$aa
  clc
  LAX_ZPG($12)      ; expect A=$7f X=$7f P=-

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
