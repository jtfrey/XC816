__XC816_DATAMOVE_TBL:       .WORD   __XC816_DATAMOVE_LD_IMM
                            .WORD   __XC816_DATAMOVE_LD_MEM
                            .WORD   __XC816_DATAMOVE_LD_IDX
                            .WORD   __XC816_DATAMOVE_LD_IND
                            .WORD   __XC816_DATAMOVE_STO_ZERO
                            .WORD   __XC816_DATAMOVE_STO_MEM
                            .WORD   __XC816_DATAMOVE_STO_IDX
                            .WORD   __XC816_DATAMOVE_STO_IND
                            .WORD   __XC816_DATAMOVE_MOV

__XC816_DATAMOVE_POSTINC:   PHP                                 ; Save bit mode
                            REP     #$20                        ; 16-bit A
                            INC     RGSTRS, X                   ; RX++
                            LDY     RBITMODE                    ; Is bit mode 8 or 16?
                            BEQ     __XC816_DATAMOVE_POSTINC_DONE
                            INC     RGSTRS, X                   ; RX++ (2 bytes)
__XC816_DATAMOVE_POSTINC_DONE:
                            PLP                                 ; Restore bit mode, fall through to
                                                                ; __XC816_DATAMOVE_LD_RET

__XC816_DATAMOVE_LD_RET:    PHP                                 ; Push the status flags…
__XC816_DATAMOVE_LD_RET2:   PLX                                 ; …so we can pull them…
                            STX     RFLAGS                      ; …and update the CPU flags…
                            RTS                                 ; before returning.
                     
                     
                     
__XC816_DATAMOVE_LD_IMM:    TYX                                 ; X <- register offset
                            JSR     __XC816_FETCH_OPERAND       ; A <- imm8|16
                            STA     RGSTRS, X                   ; RX <- imm8|16
                            BRA     __XC816_DATAMOVE_LD_RET



__XC816_DATAMOVE_LD_IDX:    TYX                                 ; X <- register offset
                            BNE     __XC816_DATAMOVE_LD_IDX_IND ; If X is now non-zero, it's
                                                                ; indexed indirect
__XC816_DATAMOVE_LD_IDX_ABS:REP     #$20                        ; Force 16-bit A
                            LDA     (RPC)                       ; A <- address from (PC)
                            INC     RPC                         ; Move PC by 2…
                            INC     RPC                         ; …bytes
                            ADC     R1                          ; A <- abs address + R1
                            STA     RARG                        ; RARG <- abs address + R1
                            ; X == 0, reuse the MEM16 path from here
                            BRA     __XC816_DATAMOVE_LD_MEMBTCK
__XC816_DATAMOVE_LD_IDX_IND:JSR     __XC816_FETCH_OFFSET        ; Y <- imm8 (offset)
                            BEQ     __XC816_DATAMOVE_LD_IDX_IND_0
                            PHP                                 ; Save bit mode
                            REP     #$20                        ; 16-bit A
                            LDA     RGSTRS, X                   ; A <- [RX]
                            STA     RARG                        ; RARG <- [RX]
                            PLP                                 ; Restore bit mode
                            LDA     (RARG), Y                   ; A <- [RX+imm8]
                            BRA     __XC816_DATAMOVE_LD_IDX_IND_WBACK
__XC816_DATAMOVE_LD_IDX_IND_0:
                            LDA     (RGSTRS, X)                 ; A <- [RX]
__XC816_DATAMOVE_LD_IDX_IND_WBACK:
                            STA     R0
                            BRA     __XC816_DATAMOVE_LD_RET



__XC816_DATAMOVE_LD_IND:    TYX                                 ; X <- register offset
                            BEQ     __XC816_DATAMOVE_LD_SPCL    ; RX == 0, special sources
                            LDA     (RGSTRS, X)                 ; A <- [RX]
                            STA     R0                          ; R0 <- A
                            BRA     __XC816_DATAMOVE_POSTINC
__XC816_DATAMOVE_LD_SPCL:   LDX     RBITMODE                    ; (0=8;1=16)
                            LDA     RFLAGS, X                   ; since RPC is right after
                                                                ; RFLAGS, the bit mode indexes
                                                                ; us into the correct item; and
                                                                ; the mode will load/store either
                            STA     R0                          ; a byte or a word!
                            BRA     __XC816_DATAMOVE_LD_RET


__XC816_DATAMOVE_LD_MEM:    TYX                                 ; X <- register offset
                            REP     #$20                        ; Force 16-bit A
                            LDA     (RPC)                       ; A <- address from (PC)
                            STA     RARG                        ; target address in RARG
                            INC     RPC                         ; Move PC by 2…
                            INC     RPC                         ; …bytes
__XC816_DATAMOVE_LD_MEMBTCK:LDY     RBITMODE                    ; (0=8;1=16)
                            BNE     __XC816_DATAMOVE_LD_MEM16
                            SEP     #$20                        ; Back to 8-bit A
__XC816_DATAMOVE_LD_MEM16:  LDA     (RARG)                      ; A <- ((PC))
                            STA     RGSTRS, X                   ; RX <- A = ((PC))
                            PHP
                            JMP     __XC816_DATAMOVE_LD_RET2
                            
                            

__XC816_DATAMOVE_STO_ZERO:  TYX                                 ; X <- register offset
                            STZ     RGSTRS, X                   ; RX <- 0
                            RTS



__XC816_DATAMOVE_STO_IDX:
                            TYX                                 ; X <- register offset
                            BNE     __XC816_DATAMOVE_STO_IDX_IND ; If X is now non-zero, it's
                                                                ; indexed indirect
__XC816_DATAMOVE_STO_IDX_ABS:
                            REP     #$20                        ; Force 16-bit A
                            LDA     (RPC)                       ; A <- address from (PC)
                            INC     RPC                         ; Move PC by 2…
                            INC     RPC                         ; …bytes
                            ADC     R1                          ; A <- abs address + R1
                            STA     RARG                        ; RARG <- abs address + R1
                            ; X == 0, reuse the MEM16 path from here
                            BRA     __XC816_DATAMOVE_STO_MEMBTCK
__XC816_DATAMOVE_STO_IDX_IND:
                            JSR     __XC816_FETCH_OFFSET        ; Y <- imm8 (offset)
                            BEQ     __XC816_DATAMOVE_STO_IDX_IND_0
                            PHP                                 ; Save bit mode
                            REP     #$20                        ; 16-bit A
                            LDA     RGSTRS, X                   ; A <- [RX]
                            STA     RARG                        ; RARG <- [RX]
                            PLP                                 ; Restore bit mode
                            LDA     R0                          ; A <- R0
                            STA     (RARG), Y                   ; [RX+imm8] <- A = R0
                            RTS
__XC816_DATAMOVE_STO_IDX_IND_0:
                            LDA     R0                          ; A <- R0
                            STA     (RGSTRS, X)                 ; [RX] <- A = R0
                            RTS

__XC816_DATAMOVE_STO_IND:   TYX                                 ; X <- register offset
                            BEQ     __XC816_DATAMOVE_STO_SPCL   ; RD == 0, special dests
                            PHP                                 ; Save bit mode
                            REP     #$20
                            DEC     RGSTRS, X                   ; RX--
                            LDY     RBITMODE
                            BEQ     __XC816_DATAMOVE_PREDEC_DONE
                            DEC     RGSTRS, X                   ; RX-- (2 bytes)
__XC816_DATAMOVE_PREDEC_DONE:
                            PLP                                 ; Restore bit mode
                            LDA     R0                          ; A <- R0
                            STA     (RGSTRS, X)                 ; [RX] <- A = R0
                            RTS
__XC816_DATAMOVE_STO_SPCL:  LDX     RBITMODE                    ; (0=8;1=16)
                            LDA     R0                          ; Depending on mode, either the
                                                                ; LSB or the full word will be
                                                                ; loaded.  The bit mode is our
                                                                ; offset to FLAGS or PC, so we store
                            STA     RFLAGS, X                   ; the accum there
                            RTS
                            
__XC816_DATAMOVE_STO_MEM:   TYX                                 ; X <- register offset
                            REP     #$20                        ; Force 16-bit A
                            LDA     (RPC)                       ; A <- address from (PC)
                            STA     RARG                        ; target address in RARG
                            INC     RPC                         ; Move PC by 2…
                            INC     RPC                         ; …bytes
__XC816_DATAMOVE_STO_MEMBTCK:
                            LDY     RBITMODE                    ; (0=8;1=16)
                            BNE     __XC816_DATAMOVE_STO_MEM16
                            SEP     #$20                        ; Back to 8-bit A
__XC816_DATAMOVE_STO_MEM16: LDA     RGSTRS, X                   ; A <- RX
                            STA     (RARG)                      ; ((PC)) <- A = RX
                            PHP
                            JMP     __XC816_DATAMOVE_LD_RET2


__XC816_DATAMOVE_MOV:       PHP                                 ; Save target mode
                            SEP     #$20                        ; Ensure 8-bit A
                            ;
                            ; Y holds the destination register offset
                            ; We need to decode the source register from the
                            ; copy of the decoded 000TTTT0 byte in RARG
                            ;
                            LDA     RARG                        ; 0001KXX0
                            AND     #%00000110                  ; 00000XX0
                            TAX                                 ; X <- source register offset
                            ;
                            ; Go the 8- or 16-bit path now
                            ;
                            LDA     RBITMODE
                            BEQ     __XC816_DATAMOVE_MOV8
                            
__XC816_DATAMOVE_MOV16:     ;
                            ; Do we byteswap the word?
                            ;
                            LDA     RARG                        ; 0001SXX0
                            BIT     #%00001000                  ; 0000S000
                            BNE     __XC816_DATAMOVE_MOV16_SWAP
__XC816_DATAMOVE_MOV16_REG: PLP                                 ; Restore bit mode
                            LDA     RGSTRS, X                   ; A <- RX
                            PHP                                 ; Preserve status bits for RET2
                            TYX
                            STA     RGSTRS, X                   ; RD <- A = RX
                            JMP     __XC816_DATAMOVE_LD_RET2
__XC816_DATAMOVE_MOV16_SWAP:PLP                                 ; Restore bit mode
                            LDA     RGSTRS, X                   ; A <- RX
                            XBA                                 ; A <- [RX.LO|RX.HI]
                            PHP                                 ; Preserve status bits for RET2
                            TYX
                            STA     RGSTRS, X                   ; RD <- A = [RX.LO|RX.HI]
                            JMP     __XC816_DATAMOVE_LD_RET2
__XC816_DATAMOVE_MOV8:      PLP                                 ; Restore bit mode (already in 8-bit
                                                                ; but we must pop it anyway)
                            LDA     RGSTRS, X                   ; A <- RX.L
                            PHP                                 ; Preserve status bits for RET2
                            TYX
                            STA     RGSTRS, X                   ; RD.L <- A = RX.L
                            ;
                            ; Do we keep the MSB of RD or zero it?
                            ;
                            LDA     RARG                        ; 0001KXX0
                            BIT     #%00001000                  ; 0000K000
                            BNE     __XC816_DATAMOVE_MOV_EXIT
                            STZ     RGSTRS+1, X                 ; RD.H <- 0
__XC816_DATAMOVE_MOV_EXIT:  JMP     __XC816_DATAMOVE_LD_RET2
