;;;
;;; Data movement instructions
;;;
__XC816_DATAMOVE:           ;
                            ; 1WTTTTRR
                            ;
                            PHA                                 ; 1WTTTTRR on stack
                            ASL                                 ; WTTTTRR0, C=1
                            STZ     RBITMODE
                            BPL     __XC816_DATAMOVE_DECODE
                            INC     RBITMODE
__XC816_DATAMOVE_DECODE:    AND     #%00000110                  ; A <- 00000RR0
                            TAY                                 ; Y <- register offset
                            PLA                                 ; A <- 1WTTTTRR
                            LSR                                 ; A <- 01WTTTTR
                            AND     #%00011110                  ; A <- 000TTTT0
                            BIT     #%00010000                  ; Is it a MOV instruction?
                            BEQ     __XC816_DATAMOVE_BITMODE
                            STA     RARG                        ; RARG <- 000TTTT0
                            LDA     #%00010000                  ; MOV is sub-decoded
__XC816_DATAMOVE_BITMODE:   TAX                                 ; X <- subroutine index
                            LDA     RBITMODE
                            BEQ     __XC816_DATAMOVE_DISPATCH
                            REP     #$20                        ; 16-bit mode
__XC816_DATAMOVE_DISPATCH:  JSR     (__XC816_DATAMOVE_TBL, X)   ; Jump to handler subroutine
                            SEP     #$20
                            ;
                            ; Each handler will take care of storing flags when necessary
                            ;
                            BRA     __XC816_LOOP
