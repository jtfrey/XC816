;;;
;;; Carry flag manipulation
;;;
__XC816_CARRY:              ASL                                 ; 0------- << 1
                            BPL     __XC816_RET                 ; bit 7 is 1, carry flag manipulate
                            ;
                            ; 1C000000
                            ;
                            ASL                                 ; C0000000, C=1
                            BMI     __XC816_XCN
__XC816_CARRY_CLEAR:        LDA     #%00000001                  ; C is bit 0 in flags
                            TRB     RFLAGS                      ; clear C bit
                            JMP     __XC816_LOOP
__XC816_XCN:                LDA     RFLAGS                      ; Get the status bits
                            TAY                                 ; Stash a copy in Y
                            AND     #%01111110                  ; 0V----Z0
                            LSR                                 ; 00V----Z
                            STA     RFLAGS                      ; N and C are cleared now
                            TYA                                 ; A <- original value
                            ASL                                 ; Shift the N bit into C
                            ROL     RFLAGS                      ; 0V----ZN
                            ASL     RFLAGS                      ; V----ZN0
                            TYA                                 ; A <- original value
                            LSR                                 ; Shift the C bit into C
                            ROR     RFLAGS                      ; CV----ZN
                            JMP     __XC816_LOOP

;;;
;;; Return to address in R3
;;;
__XC816_RET:                LDA     R3
                            STA     RPC
                            LDA     R3+1
                            STA     RPC+1
                            JMP     __XC816_LOOP