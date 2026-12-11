; Macros for the unofficial opcodes, which xa can't assemble. Names match
; PcState / cpu_state_pkg.sv. Use like an instruction - `SLO_ZPG($10)`,
; `ANC_IMMa($80)`, `SLO_ABS(label)`, or a bare `NOP_IMPa` for implied ones.
; Operands are expressions, so `#` is not used for immediates.
;
; Defines only, so it can be included anywhere. Regenerate if cpu_state_pkg.sv
; gains or renames unofficial opcodes.

#define SLO_XID(a) .byte $03, a
#define NOP_ZPGa(a) .byte $04, a
#define SLO_ZPG(a) .byte $07, a
#define ANC_IMMa(a) .byte $0b, a
#define NOP_ABS(a) .byte $0c, <(a), >(a)
#define SLO_ABS(a) .byte $0f, <(a), >(a)
#define SLO_IDY(a) .byte $13, a
#define NOP_ZPXa(a) .byte $14, a
#define SLO_ZPX(a) .byte $17, a
#define NOP_IMPa .byte $1a
#define SLO_ABY(a) .byte $1b, <(a), >(a)
#define NOP_ABXa(a) .byte $1c, <(a), >(a)
#define SLO_ABX(a) .byte $1f, <(a), >(a)
#define RLA_XID(a) .byte $23, a
#define RLA_ZPG(a) .byte $27, a
#define ANC_IMMb(a) .byte $2b, a
#define RLA_ABS(a) .byte $2f, <(a), >(a)
#define RLA_IDY(a) .byte $33, a
#define NOP_ZPXb(a) .byte $34, a
#define RLA_ZPX(a) .byte $37, a
#define NOP_IMPb .byte $3a
#define RLA_ABY(a) .byte $3b, <(a), >(a)
#define NOP_ABXb(a) .byte $3c, <(a), >(a)
#define RLA_ABX(a) .byte $3f, <(a), >(a)
#define SRE_XID(a) .byte $43, a
#define NOP_ZPGb(a) .byte $44, a
#define SRE_ZPG(a) .byte $47, a
#define ALR_IMM(a) .byte $4b, a
#define SRE_ABS(a) .byte $4f, <(a), >(a)
#define SRE_IDY(a) .byte $53, a
#define NOP_ZPXc(a) .byte $54, a
#define SRE_ZPX(a) .byte $57, a
#define NOP_IMPc .byte $5a
#define SRE_ABY(a) .byte $5b, <(a), >(a)
#define NOP_ABXc(a) .byte $5c, <(a), >(a)
#define SRE_ABX(a) .byte $5f, <(a), >(a)
#define RRA_XID(a) .byte $63, a
#define NOP_ZPGc(a) .byte $64, a
#define RRA_ZPG(a) .byte $67, a
#define ARR_IMM(a) .byte $6b, a
#define RRA_ABS(a) .byte $6f, <(a), >(a)
#define RRA_IDY(a) .byte $73, a
#define NOP_ZPXd(a) .byte $74, a
#define RRA_ZPX(a) .byte $77, a
#define NOP_IMPd .byte $7a
#define RRA_ABY(a) .byte $7b, <(a), >(a)
#define NOP_ABXd(a) .byte $7c, <(a), >(a)
#define RRA_ABX(a) .byte $7f, <(a), >(a)
#define NOP_IMMa(a) .byte $80, a
#define NOP_IMMb(a) .byte $82, a
#define SAX_XID(a) .byte $83, a
#define SAX_ZPG(a) .byte $87, a
#define NOP_IMMc(a) .byte $89, a
#define XAA_IMM(a) .byte $8b, a
#define SAX_ABS(a) .byte $8f, <(a), >(a)
#define AHX_IDY(a) .byte $93, a
#define SAX_ZPY(a) .byte $97, a
#define TAS_ABY(a) .byte $9b, <(a), >(a)
#define SHY_ABX(a) .byte $9c, <(a), >(a)
#define SHX_ABY(a) .byte $9e, <(a), >(a)
#define AHX_ABY(a) .byte $9f, <(a), >(a)
#define LAX_XID(a) .byte $a3, a
#define LAX_ZPG(a) .byte $a7, a
#define LAX_IMM(a) .byte $ab, a
#define LAX_ABS(a) .byte $af, <(a), >(a)
#define LAX_IDY(a) .byte $b3, a
#define LAX_ZPY(a) .byte $b7, a
#define LAS_ABY(a) .byte $bb, <(a), >(a)
#define LAX_ABY(a) .byte $bf, <(a), >(a)
#define NOP_IMMd(a) .byte $c2, a
#define DCP_XID(a) .byte $c3, a
#define DCP_ZPG(a) .byte $c7, a
#define AXS_IMM(a) .byte $cb, a
#define DCP_ABS(a) .byte $cf, <(a), >(a)
#define DCP_IDY(a) .byte $d3, a
#define NOP_ZPXe(a) .byte $d4, a
#define DCP_ZPX(a) .byte $d7, a
#define NOP_IMPe .byte $da
#define DCP_ABY(a) .byte $db, <(a), >(a)
#define NOP_ABXe(a) .byte $dc, <(a), >(a)
#define DCP_ABX(a) .byte $df, <(a), >(a)
#define NOP_IMMe(a) .byte $e2, a
#define ISC_XID(a) .byte $e3, a
#define ISC_ZPG(a) .byte $e7, a
#define SBC_IMM_U(a) .byte $eb, a
#define ISC_ABS(a) .byte $ef, <(a), >(a)
#define ISC_IDY(a) .byte $f3, a
#define NOP_ZPXf(a) .byte $f4, a
#define ISC_ZPX(a) .byte $f7, a
#define NOP_IMPf .byte $fa
#define ISC_ABY(a) .byte $fb, <(a), >(a)
#define NOP_ABXf(a) .byte $fc, <(a), >(a)
#define ISC_ABX(a) .byte $ff, <(a), >(a)
