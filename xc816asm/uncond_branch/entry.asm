;;;
;;; Unconditional branch/jump
;;;
__XC816_UNCONDBRANCH:       ASL                                 ; 0------- << 1
                            BPL     __XC816_CARRY               ; bit 7 is 1, uncond branch
                            ;
                            ; 1RL00000
                            ;
                            ASL                                 ; RL000000, C=1
                            ASL                                 ; L0000000, C=R
                            ;
                            ; If C=0, this is an absolute jump and is easier to handle
                            ;
                            BCC     __XC816_UNCONDBRANCH_ABS
                            ;
                            ; Since L ended up in bit 7 on the ASL above, one more
                            ; shift will place it in C; and since C=R the value of
                            ; R can be shifted back into A.  Since R=1 to get here,
                            ; that makes A non-zero and Z=0.  So flags will be set
                            ; for the relative branch!
                            ROL                                 ; 0000000R, C=L
                            JSR     __XC816_PC_BRANCH_REL
                            BRA     __XC816_LOOP
__XC816_UNCONDBRANCH_ABS:   ;
                            ; A has L0000000, C=R, flags from the ASL
                            ;
                            REP     #$20                        ; 16-bit A
                            PHP
                            JSR     __XC816_FETCH_OPERAND16     ; A <- simm16
                            PLP
                            BPL     __XC816_UNCONDBRANCH_ABS_NOL
                            LDX     RPC
                            STX     R3
                            LDX     RPC+1
                            STX     R3+1                        ; R3 <- PC
__XC816_UNCONDBRANCH_ABS_NOL:
                            STA     RPC
                            SEP     #$20                        ; 8-bit A
                            JMP     __XC816_LOOP
