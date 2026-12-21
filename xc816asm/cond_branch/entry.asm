;;;
;;; Conditional branch
;;;
__XC816_CONDBRANCH:         ASL                                 ; 0------- << 1
                            BPL     __XC816_UNCONDBRANCH        ; bit 7 is 1, cond branch
                            ;
                            ; 1CCC0000
                            ;
                            ASL                                 ; CCC00000, C=1
                            ASL                                 ; CC000000, C=REG|NEG
                            PHP                                 ; Save the C=REG|NEG 
                            CLC
__XC816_CONDBRANCH_COND:    ROL                                 ; C0000000, C=C
                            ROL                                 ; 0000000C, C=C
                            ROL                                 ; 000000CC, C=0
                            TAX                                 ; X <- condition bitmask index
                            ;
                            ; Get the status byte and invert if necessary
                            ;
                            LDA     RFLAGS                      ; A <- STATUS
                            PLP
                            BCC     __XC816_CONDBRANCH_TEST
                            CLC
                            EOR     #$FF                        ; A <- ~STATUS
__XC816_CONDBRANCH_TEST:    AND     __XC816_CONDBRANCH_PMASK, X
                            ;
                            ; C=0 and Z reflects whether or not the desired status
                            ; flag was set/clear
                            ;
                            JSR     __XC816_PC_BRANCH_REL       ; Update the PC
                            BRA     __XC816_LOOP