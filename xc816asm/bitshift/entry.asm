;;;
;;; Bitshift
;;;
__XC816_BITSHIFT:           ASL                                 ; 0------- << 1
                            BPL     __XC816_CONDBRANCH          ; bit 7 is 1, bit shift
                            ;
                            ; 1WORR000
                            ;
                            PHA
                            AND     #%00011000                  ; 000RR000
                            LSR                                 ; 0000RR00
                            LSR                                 ; 00000RR0
                            TAX                                 ; X <- register offset
                            PLA
                            ASL                                 ; WORR0000, C=1
                            ASL                                 ; ORR00000, C=W
                            BCC     __XC816_BITSHIFT_8
                            REP     #$20                        ; 16-bit A
__XC816_BITSHIFT_8:         BPL     __XC816_BITSHIFT_LEFT
                            JSR     __XC816_LOADCARRY           ; Set Carry flag
                            ROR     RGSTRS, X                   ; RX = (RX >> 1) | (C << 8/16)
                            BRA     __XC816_BITSHIFT_EXIT
__XC816_BITSHIFT_LEFT:      JSR     __XC816_LOADCARRY           ; Set Carry flag
                            ROL     RGSTRS, X                   ; RX = (RX << 1) + C
__XC816_BITSHIFT_EXIT:      PHP
                            SEP     #$20                        ; Force 8-bit A
                            PLX
                            STX     RFLAGS
                            BRA     __XC816_LOOP