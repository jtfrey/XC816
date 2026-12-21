__XC816_ARITHMETIC_TBL:     .WORD   __XC816_ARITHMETIC_ADD_RR_IMM
                            .WORD   __XC816_ARITHMETIC_SUB_RR_IMM
                            .WORD   __XC816_ARITHMETIC_ADD_00_RR
                            .WORD   __XC816_ARITHMETIC_SUB_00_RR
                            .WORD   __XC816_ARITHMETIC_INC_RR
                            .WORD   __XC816_ARITHMETIC_DEC_RR
                            .WORD   __XC816_ARITHMETIC_CMP_RR_IMM
                            .WORD   __XC816_ARITHMETIC_CMP_00_RR

__XC816_ARITHMETIC_ADD_RR_IMM:
                            TYX                                 ; X <- register offset
                            JSR     __XC816_LOADCARRY           ; Set carry flag
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            ADC     RGSTRS, X                   ; A <- A + RX
                            STA     RGSTRS, X                   ; RX <- imm8|16 + RX
                            RTS
__XC816_ARITHMETIC_SUB_RR_IMM:
                            TYX                                 ; X <- register offset
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            STA     RARG                        ; RARG <- imm8|16
                            JSR     __XC816_LOADCARRY           ; Set carry flag
                            LDA     RGSTRS, X                   ; A <- RX
                            SBC     RARG                        ; A <- RX - RARG
                            STA     RGSTRS, X                   ; RX <- imm8|16 - RX
                            RTS
__XC816_ARITHMETIC_ADD_00_RR:
                            TYX                                 ; X <- register offset
                            JSR     __XC816_LOADCARRY           ; Set carry flag
                            LDA     R0                          ; A <- R0
                            ADC     RGSTRS, X                   ; A <- A + RX
                            STA     R0                          ; R0 <- R0 + RX
                            RTS
__XC816_ARITHMETIC_SUB_00_RR:
                            TYX                                 ; X <- register offset
                            JSR     __XC816_LOADCARRY           ; Set carry flag
                            LDA     R0                          ; A <- R0
                            SBC     RGSTRS, X                   ; A <- A - RX
                            STA     R0                          ; R0 <- R0 - RX
                            RTS
__XC816_ARITHMETIC_INC_RR:  TYX                                 ; X <- register offset
                            INC     RGSTRS, X                   ; RX++
                            RTS
__XC816_ARITHMETIC_DEC_RR:  TYX                                 ; X <- register offset
                            DEC     RGSTRS, X                   ; RX--
                            RTS
__XC816_ARITHMETIC_CMP_RR_IMM:
                            TYX                                 ; X <- register offset
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16 operand
                            STA     RARG                        ; imm8|16 operand on stack
                            LDA     RGSTRS, X                   ; A <- RX
                            CMP     RARG                        ; RX == imm8|16 ?
                            RTS
__XC816_ARITHMETIC_CMP_00_RR:
                            TYX                                 ; X <- register offset
                            LDA     RGSTRS                      ; A <- R0
                            CMP     RGSTRS, X                   ; A CMP RX
                            RTS




