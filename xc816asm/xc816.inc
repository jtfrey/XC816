;
; Our registers live in the direct page.
;
.DEFINE RGSTRS              $00             ; base address of register file
.DEFINE R0                  RGSTRS          ; $00, register#0, 16-bit
.DEFINE R1                  R0+2            ; $02, register#1, 16-bit
.DEFINE R2                  R1+2            ; $04, register#2, 16-bit
.DEFINE R3                  R2+2            ; $06, register#3, 16-bit
.DEFINE RFLAGS              R3+2            ; $08, CPU status flags, 8-bit
.DEFINE RPC                 RFLAGS+1        ; $09, program counter, 16-bit
.DEFINE RZERO               RPC+2           ; $0B, zero-valued register, 16-bit
.DEFINE RARG                RZERO+2         ; $0D, decoded argument, 16-bit
.DEFINE RBITMODE            RARG+2          ; $0F, decoded bit depth (0=8;1=16), 8-bit
