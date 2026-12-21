;;;
;;; Arithmetic instructions
;;;
__XC816_ARITHMETIC:         BIT     #%01000000                  ; test bit 6 (arithmetic)
                            BEQ     __XC816_BITLOGIC            ; next set of instructions is
                                                                ; bitwise logic
                            ;
                            ; 01WTTORR
                            ;
                            ROR                                 ; -01WTTOR, C=R
                            ROR                                 ; R-01WTTO, C=R
                            STZ     RARG                        ; RARG <- 00000000
                            ROL     RARG                        ; RARG <- 0000000R
                            ASL                                 ; -01WTTO0, C=R
                            ROL     RARG                        ; RARG <- 000000RR
                            ASL     RARG                        ; RARG <- 00000RR0
                            LDY     RARG                        ; Y <- register offset
                            BIT     #%00010000                  ; Is W set?
                            PHP                                 ; Stash the status from W check
                            AND     #%00001110                  ; A <- 0000TTO0
                            TAX
                            ;
                            ; X holds the offset in the ALU subroutine table, and
                            ; Y holds the offset to the register operand
                            ;
                            STZ     RBITMODE                    ; RBITMODE <- 0 = 8-bit
                            PLP                                 ; Restore the saved W check
                            BEQ     __XC816_ARITHMETIC_DISPATCH
                            INC     RBITMODE                    ; RBITMODE <- 1 = 16-bit
                            REP     #$20                        ; 16-bit A
__XC816_ARITHMETIC_DISPATCH:JSR     (__XC816_ARITHMETIC_TBL, X) ; Jump to handler subroutine
                            SEP     #$20
                            PHP
                            PLX
                            STX     RFLAGS                      ; Save status flags
                            BRA     __XC816_LOOP                ; Next instruction                            
