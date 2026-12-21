;
; __XC816_INIT
;
; Initialize the register file.  The CPU is expected to be in
; 16-bit accumulator mode.
;
__XC816_INIT:               STZ     R0
                            STZ     R1
                            STZ     R2
                            STZ     R3
                            STZ     RPC
                            STZ     RZERO
                            STZ     RARG
                            STZ     RBITMODE                    ; covers RFLAGS, too
                            RTS

;
; __XC816_FETCH_OPERAND
;
; Uses the 0|1 value of RBITMODE to selectively load either
; an 8- or 16-bit operand from the current PC.  The PC is
; incremented 1 or 2 bytes, respectively.
;
; If the bit mode is explicit the depth-specific labels
; can be used as entry points:
;
;     __XC816_FETCH_OPERAND16
;     PC++, fetch a 16-bit operand, PC++
;
;     __XC816_FETCH_OPERAND8
;     PC++, fetch an 8-bit operand
;
; Register Y is clobbered.  On exit, register A has the
; loaded operand value and flags will be set according
; to an LDA operation.
;
__XC816_FETCH_OPERAND:      LDY     RBITMODE                    ; Y <- RBITMODE = (0=8;1=16)
                            BEQ     __XC816_FETCH_OPERAND8
__XC816_FETCH_OPERAND16:    LDA     (RPC)
                            INC     RPC
                            INC     RPC
                            RTS
__XC816_FETCH_OPERAND8:     LDA     (RPC)
                            INC     RPC
                            BNE     __XC816_FETCH_OPERAND8_2
                            INC     RPC+1
__XC816_FETCH_OPERAND8_2:   RTS

;
; __XC816_FETCH_OFFSET
;
; Advance the PC and load an 8-bit value into the Y register.
;
__XC816_FETCH_OFFSET:       PHP                                 ; Save for restoring bit mode
                            SEP     #$20                        ; 8-bit A
                            JSR     __XC816_FETCH_OPERAND8
                            PLP                                 ; Restore bit mode
                            TAY
                            RTS

;
; __XC816_LOADCARRY
;
; Fill-in the 65816 Carry flag using the value present in the
; virtual CPU's status register.  Works regardless of the current
; bit mode of the accumulator.
;
; Clobbers the A register.
;
__XC816_LOADCARRY:          LDA     RFLAGS                      ; [--------]nv----zc
                            LSR                                 ; [0-------]-nv----z, C=c
                            RTS

;
; __XC816_PC_BRANCH_REL
;
; After a branch instruction has had its condition evaluated and the
; status register contains the branch state:
;
;   Z=1         branch not taken
;   Z=0         branch taken
;   C=1         linking
;   C=0         non-linking
;
; this subroutine consumes the 8-bit offset operand and updates the
; PC if the branch was taken.
;
; Clobbers the A register.
;
__XC816_PC_BRANCH_REL:      PHP                                 ; Save the incoming status flags
                            LDA     (RPC)                       ; A <- 8-bit signed offset
                            STA     RARG
                            INC     RPC                         ; Increment the PC
                            BNE     __XC816_PC_BRANCH_REL_NO_CARRY
                            INC     RPC+1
__XC816_PC_BRANCH_REL_NO_CARRY:
                            PLP
                            BEQ     __XC816_PC_BRANCH_REL_EXIT  ; Z=1, no branch
                            BCC     __XC816_PC_BRANCH_REL_NOLINK; C=0, no linking
                            LDA     RPC
                            STA     R3
                            LDA     RPC+1
                            STA     R3+1
__XC816_PC_BRANCH_REL_NOLINK:
                            LDA     RARG                        ; A <- 8-bit signed offset
                            REP     #$20                        ; 16-bit A
                            .a16
                            BMI     __XC816_PC_BRANCH_REL_SXTND
                            AND     #$007F                      ; Positive 8-bit value
                            BRA     __XC816_PC_BRANCH_REL_CALC
__XC816_PC_BRANCH_REL_SXTND:ORA     #$FF00                      ; Sign-extend the negative value
__XC816_PC_BRANCH_REL_CALC: CLC
                            ADC     RPC                         ; A <- 16-bit offset + PC
                            STA     RPC                         ; PC <- PC + offset
                            SEP     #$20                        ; 8-bit A
                            .a8
__XC816_PC_BRANCH_REL_EXIT:
                            RTS
                            