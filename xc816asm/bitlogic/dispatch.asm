__XC816_BITLOGIC_TBL:       .WORD   __XC816_BITLOGIC_NOT
                            .WORD   __XC816_BITLOGIC_AND
                            .WORD   __XC816_BITLOGIC_OR
                            .WORD   __XC816_BITLOGIC_XOR

__XC816_BITLOGIC_NOT:       TYX                                 ; X <- register offset
                            LDA     RZERO
                            DEC                                 ; 8- or 16-bit $FF[FF]
                            EOR     RGSTRS, X                   ; $FF[FF] ^ RX
                            STA     RGSTRS, X                   ; Write back to RX; flags still set
                            RTS
                            
__XC816_BITLOGIC_AND:       CPY     #0                          ; R0 uses immediate value
                            BNE     __XC816_BITLOGIC_AND_RR
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            BRA     __XC816_BITLOGIC_AND_CALC
__XC816_BITLOGIC_AND_RR:    TYX                                 ; X <- register offset
                            LDA     RGSTRS, X                   ; A <- RX
__XC816_BITLOGIC_AND_CALC:  AND     R0
                            STA     R0
                            RTS

__XC816_BITLOGIC_OR:        CPY     #0                          ; R0 uses immediate value
                            BNE     __XC816_BITLOGIC_OR_RR
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            BRA     __XC816_BITLOGIC_OR_CALC
__XC816_BITLOGIC_OR_RR:     TYX                                 ; X <- register offset
                            LDA     RGSTRS, X                   ; A <- RX
__XC816_BITLOGIC_OR_CALC:   ORA     R0
                            STA     R0
                            RTS

__XC816_BITLOGIC_XOR:       CPY     #0                          ; R0 uses immediate value
                            BNE     __XC816_BITLOGIC_XOR_RR
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            BRA     __XC816_BITLOGIC_XOR_CALC
__XC816_BITLOGIC_XOR_RR:    TYX                                 ; X <- register offset
                            LDA     RGSTRS, X                   ; A <- RX
__XC816_BITLOGIC_XOR_CALC:  EOR     R0
                            STA     R0
                            RTS