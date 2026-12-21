;;;
;;; Bitwise logical instructions
;;;
__XC816_BITLOGIC:           ASL                                 ; 00------ << 1
                            ASL                                 ; 0------0 << 1
                            BPL     __XC816_BITSHIFT            ; bit 7 is 1, bit logic
                            ;
                            ; 1WOOTT00
                            ;
                            LSR                                 ; 01WOOTT0
                            PHA                                 ; stash for the op isolation
                            AND     #%00000110                  ; 00000TT0
                            TAY                                 ; Y <- register offset
                            PLA                                 ; Restore A <- 01WOOTT0
                            STZ     RBITMODE                    ; RMODE <- 0 = 8-bit
                            BIT     #%00100000                  ; W bit?
                            PHP                                 ; Stash W bit test on stack
                            BEQ     __XC816_BITLOGIC_OPCODE
                            INC     RBITMODE                    ; RMODE <- 1 = 16-bit
__XC816_BITLOGIC_OPCODE:    ;
                            ; A has 01WOOTT0
                            ;
                            LSR                                 ; 001WOOTT
                            LSR                                 ; 0001WOOT
                            AND     #%00000110                  ; 00000OO0
                            TAX
                            ;
                            ; X holds the offset in the bitlogic subroutine table, and
                            ; Y holds the offset to the register operand
                            ;
                            PLP                                 ; Restore W bit test
                            BEQ     __XC816_BITLOGIC_DISPATCH
                            REP     #$20                        ; 16-bit A
__XC816_BITLOGIC_DISPATCH:  JSR     (__XC816_BITLOGIC_TBL, X)   ; Jump to handler subroutine
                            SEP     #$20
                            PHP
                            PLX
                            STX     RFLAGS                      ; Save status flags
                            BRA     __XC816_LOOP                ; Next instruction