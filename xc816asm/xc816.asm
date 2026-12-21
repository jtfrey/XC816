;;
;; XC816 - eXtra Compact Instruction Set Architecture
;;


.INCLUDE    "XC816.inc"

;
; XC816
;
; This entry point can be used to execute code at an arbitrary
; location in memory.  The pointer is passed in the X register.
; If X/Y are in 16-bit mode then a full 16-bit pointer can be
; passed.  In 8-bit mode the address is in the zero page.
;
XC816:                      PHP                                 ; So we can restore the bit mode
                            REP     #$20                        ; 16-bit A
                            .a16
                            JSR     __XC816_INIT                ; Initialize the register file
                            STX     RPC                         ; Depending on the current mode
                                                                ; this will set the LSB or the full
                                                                ; 16-bit word.
                            SEP     #$30                        ; 8-bit X/Y/A
                            .a8
                            .i8
                            JSR     __XC816_LOOP                ; Execute the runloop
                            
                            PLP                                 ; Restore whatever mode the CPU was
                            RTS                                 ; in prior to entry, and return

;
; XC816_INLINE
;
; This entry point can be used to execute code that exists
; inline with the JSR to this subroutine.  The return address
; on the stack is incremented and used as the PC for XC816.
; Once the HALT instruction in encountered execution returns to
; this subroutine and the XC816 PC is decremented and pushed back
; onto the stack as the return address from this subroutine.
;
; Note that that implies that the HALT instruction _MUST_ occur
; as the last instruction of an inline XC816 program!
;
XC816_INLINE:               PHP                                 ; So we can restore the bit mode
                            PLX                                 ; Hold onto it in X for a moment
                            REP     #$20                        ; 16-bit A
                            .a16
                            JSR     __XC816_INIT                ; Initialize the register file
                            ;
                            ; the program counter comes from the return
                            ; address on the stack, which will be one byte
                            ; below the actual first XC816 instruction.
                            ;
                            PLA                                 ; A <- Return address
                            INC                                 ; First program byte is after the
                                                                ; calling JSR
                            STA     RPC
                            SEP     #$30                        ; 8-bit X/Y, A
                            .a8
                            .i8
                            PHX                                 ; Push the original bit mode (in X)
                            JSR     __XC816_LOOP
                            PLX                                 ; Pull the original bit mode (to X)
                            REP     #$20                        ; 16-bit A
                            .a16
                            LDA     RPC                         ; XC816 PC = the address of the
                                                                ; HALT instruction, which is where
                                                                ; we should return
                            PHA                                 ; modified return address
                            PHX                                 ; Original bit mode onto stack…
                            PLP                                 ; …and restore that mode…
                            RTS                                 ; …then return
                            .i8
                            .a8
                            
;
; __XC816_DECODE
;
; Starts the decoding procedure by checking bit 7 of the
; opcode.
;
__XC816_DECODE:             BPL     __XC816_ARITHMETIC          ; If bit 7 is set, this is a data
                                                                ; movement instruction
.INCLUDE    "data_movement/entry.asm"
.INCLUDE    "arithmetic/entry.asm"
.INCLUDE    "bitlogic/entry.asm"

;
; __XC816_LOOP
;
; The main runloop for the virtual machine.
;
__XC816_LOOP:               ;
                            ; Print the PC address, a colon, and the opcode
                            ;
                            ;LDA     RPC+1
                            ;JSR     PRNTBYTE
                            ;LDA     RPC
                            ;JSR     PRNTBYTE
                            ;LDA     #':'
                            ;JSR     FTDI_WRITE
                            LDA     (RPC)                       ; Load next opcode
                            PHA
                            ;PHA
                            ;JSR     PRNTBYTE
                            ;JSR     PRNTCRLF
                            ;PLA
                            BNE     __XC816_NOT_HALT            ; Non-zero opcode
                            PLA
                            RTS                                 ; Opcode $00 = HALT
__XC816_NOT_HALT:           INC     RPC                         ; Increment the PC
                            BNE     __XC816_NO_CARRY
                            INC     RPC+1
__XC816_NO_CARRY:           PLA
                            JMP     __XC816_DECODE

.INCLUDE    "bitshift/entry.asm"
.INCLUDE    "cond_branch/entry.asm"
.INCLUDE    "uncond_branch/entry.asm"
.INCLUDE    "carry_and_ret/entry.asm"

;
; Supporting data and dispatch subroutines associated with the decode
; and execution of XC816 instructions
;

.INCLUDE    "util.asm"
.INCLUDE    "data_movement/dispatch.asm"
.INCLUDE    "arithmetic/dispatch.asm"
.INCLUDE    "bitlogic/dispatch.asm"
.INCLUDE    "bitshift/dispatch.asm"
.INCLUDE    "cond_branch/dispatch.asm"
.INCLUDE    "uncond_branch/dispatch.asm"
.INCLUDE    "carry_and_ret/dispatch.asm"
