# XC816

In sixth grade my classroom got an Apple IIgs; in junior high school there were a number of Apple II models available.  I learned Applesoft Basic and 6502 assembly on those machines and the Laser 128EX our family got one Christmas.

The lore behind the Apple II is so extensive that despite my history with those computers, late 2026 is when I first heard of SWEET16.  All pointer and integer arithmetic in 16-bits requires multiple 8-bit 6502 opcodes to implement, and there was a significant-enough amount of it that it was just begging to be factored into subroutines.  Instead, Wozniak set aside 32 bytes of zero-page memory to act as "registers" and implemented an inline virtual CPU:  jump to a subroutine in ROM and the bytes following that `JSR` were treated as machine code:

```
  :

$307: 20 89 F6          JSR SW16      ; Execute inline SWEET16 code
;
; Begin SWEET16 machine code
;
$30A: 11 00 B8  ;         SET R1, B800  ; Source address for copy
$30D: 12 00 40  ;         SET R2, 4000  ; Dest address for copy
$310: 13 00 10  ;         SET R3, 400   ; Word count for copy
$313: 61        ; MLOOP   LDD @R1       ; R0 = *R1, R1 += 2
$314: 72        ;         STD @R2       ; *R2 = R0, R2 += 2
$315: F3        ;         DCR R3        ; Decrement 16-bit word count in R3
$316: 07 FB     ;         BNZ MLOOP     ; Loop until R3 == 0
$318: 00        ;         RTN           ; Return to 6502 mode
;
; End SWEET16 machine code
;
$319: 4C 00 40          JMP 4000      ; Jump to the code copied from B800 -> 4000
  :
```

The ROM in every Apple II effectively contained an emulator for a purely-virtual 16-bit processor.

In his BYTE article describing SWEET16 (and reproducing its source code) [^1] Wozniak ended by saying:

> And as a final thought, the ultimate modification for those who do not use the 6502 processor would be to implement a version of SWEET16 for some other microprocessor design.  The idea of a low level interpretive processor can be fruitfully implemented for a number of purposes, and achieves a limited sort of machine independence for the interpretive execution strings. … I leave it to readers to explore further possibilities for SWEET16.

Having spent a fair amount of free time familiarizing myself with ancient CPUs, writing emulators, and inventing my own ISAs, that revelation presented me with an interesting side quest:  could I create my own 16-bit ISA and implement an emulator on the WD65C816SXB single-board computer?

[^1]: Wozniak, Stephen. "SWEET16: The 6502 Dream Machine." *BYTE*, vol. 2, no. 11, 1977, pp. 150-159.

## ISA design goals

First and foremost, the ISA should be compact:  a fair breadth of instruction types and addressing modes in an 8-bit structured opcode format.  Instructions which include data (e.g. immediate mode) will embed operands inline, but the number of such instructions will be minimized.  Despite the ISA's targeting 16-bit, operations at the granularity of a single byte should be present.

A complement of general-purpose registers is desirable, with as much symmetry as possible in their use.  A 16-bit address space matches with the 16-bit nature of the CPU.  An [extensive data sheet](./XC816-ISA.md) for the ISA is summarized more briefly here.

### Registers

With just 8 bits in an opcode and a mandate for symmetry and breadth, the choice was made to provision four general-purpose registers (referenced as a 2-bit bitfield).  The bulk of instructions must reference at least one register, which leaves 6 bits for the operation and embedded operands.

- 4 x 16-bit general-purpose registers (`R0`…`R3`)
- 1 x 16-bit program counter (`PC`)
- 1 x 8-bit status flags (`FLAGS`)

Consider an instruction that adds the value of register `R1` to `R0` and writes the result back to `R0`.  Including a reference to both registers in the opcode would consume 50% of the available bits.  Symmetry would be nice, but it's just not feasible in this case.  The compromise adopted is to make `R0` an implicit destination and operand in the addition:

```
ADC      R0, R2    ; R0 + R2 → R0
```

In essence, the general-purpose `R0` acts as the *accumulator* for arithmetic and bitwise operations.  The four registers are thus given alternative conventional names indicative of their function:

| Canonical register | Conventional alias | Functional usage                    |
| :----------------: | :----------------: | :---------------------------------- |
|        `R0`        |        `A`         | Accumulator                         |
|        `R1`        |        `X`         | Indexing                            |
|        `R2`        |        `SP`        | Stack pointer                       |
|        `R3`        |        `L`         | Linking (subroutine return address) |

In some instances `R0` as an explicit operand would produce an instruction of little use:  `AND R0,R0` and `OR R0,R0` do not alter the value of the register and `XOR R0,R0` zeroes it.  In these cases the register reference bit field `00` could instead equate with an immediate mode operand:  `AND R0, #0xF000`.

### Opcode layout

Opcodes adopt a partitioning scheme whereby the number of leading 0 bits (from the MSb) indicate the class of instruction:

| Format     | Class                     |
| :--------- | :------------------------ |
| `1.......` | Data movement             |
| `01......` | Arithmetic                |
| `001.....` | Bitwise logic             |
| `0001....` | Bitshift                  |
| `00001...` | Conditional branch        |
| `000001..` | Unconditional branch      |
| `0000001.` | Carry flag clear/exchange |
| `00000001` | Return from subroutine    |
| `00000000` | Halt                      |

Clearly each class has a decreasing number of opcodes (instructions) available, with data movement being the most flexible of the classes.

### 16- vs. 8-bit

The first four classes' opcodes all include a single bit that selects operation on 16- or 8-bits, with the latter mode affecting only the least-significant byte (LSB) of a register.  For example:

```
                   ; R0 = 0x1234, R2 = 0xF00F
AND.B  R0, R2      ; 0x34 & 0x0F = 0x04 → R0.LSB
AND    R0, R2      ; 0x1204 & 0xF00F = 0x1004 → R0
```

There is no mode-switching as on the 65C816, so there is no external state dissociated from the machine code.  Instructions that move 16-bit values to/from memory require an additional cycle versus their 8-bit counterparts, but all register-to-register and in-register instructions require similar cycle counts (e.g. an 8-bit addition still uses a 16-bit ALU).

### The emulator

The [XC816 emulator for 65C816](./xc816asm) consists of around 800 bytes of machine code.  There are two entry points for program execution:

- `XC816` sets the emulator program counter to the address in the X register
- `XC816_INLINE` sets the emulator program counter to the address following the `JSR` instruction that jumped to it

The latter is the same "trick" that Wozniak used to embed SWEET16 code within 6502 programs.  When a `HALT` instruction is encountered the emulator returns to the caller.  Note that for `XC816_INLINE` the `HALT` instruction **must** be the final opcode in the program, so that the correct address — the byte before the native machine code — is synthesized for return from the subroutine.

At some point a library of XC816 helper subroutines (e.g. text i/o using the WD65C816SXB ACIA or TIDE interfaces) callable from the XC816 context might be written; for now examining the emulator's direct page variables and any data written to memory by the XC816 program must suffice.

```
                        JSR     XC816_INLINE                ; execute our emulator
;
; Begin XC816 machine code
;
 .BYTE  $D0         ;              ZERO    R0                ; accumulator will hold product
 .BYTE  $C1 $18 $00 ;              LD      R1, #24           ; multiplier
 .BYTE  $C2 $D2 $04 ;              LD      R2, #1234         ; multiplicand
 .BYTE  $02         ;              CLC
 .BYTE  $1D         ; LOOP:        ROR     R1                ; with CLC, do an LSR (bit 0 -> Carry)
 .BYTE  $0D $04     ;              BR.CC   NEXT (+4)
 .BYTE  $02         ;              CLC
 .BYTE  $69         ;              ADC     R0, R1            ; add shifted multiplicand to accumulator
 .BYTE  $09 $08     ;              BR.CS   OVERFLOW (+8)     ; on Carry, the product is > 16 bits allows
 .BYTE  $1A         ; NEXT:        ROL     R2                ; Carry is guaranteed to be clear; multiplicand *= 2
 .BYTE  $09 $05     ;              BR.CS   OVERFLOW (+5)     ; if the multiplicand is > 16 bits, we're also done
 .BYTE  $E5         ;              TST     R1                ; set N/Z status flags using value in R1
 .BYTE  $0C $F3     ;              BR.NE   LOOP (-13)        ; Carry is still clear, so jump right to bit rotate
 .BYTE  $06 $02     ;              BR      EXIT (+2)         ; R1 is zero, and that's our result code; jump to exit
 .BYTE  $D1         ; OVERFLOW:    ZERO    R1                ; Set R1 to zero…
 .BYTE  $71         ;              INC     R1                ; …then increment to 1, our result code code
 .BYTE  $DC $00 $20 ; EXIT:        STO     $2000, R0         ; (Partial) product goes in $2000
 .BYTE  $DD $02 $20 ;              STO     $2002, R1         ; Result code goes in $2002
 .BYTE  $00         ;              HALT                      ; Exit the emulator
;
; End XC816 machine code
;
                        LDA     $2002
                        BNE     OVERFLOW
                         :
```

## System design goals

Beyond the implementation of the ISA as a virtual CPU on the WD65C816, using it as the basis for a full system design is also fun — and meets with Wozniak's thoughts on machine independence of such hypothetical ISAs.  An emulator written in C with I/O subsystems and greater sophistication than the WD65C816SXP affords was the goal.

Key aspects from the [notes on the system design](./XC816-SYSTEM.md) are summarized here.

### Memory layout

The 16-bit address bus makes a 64 KiB memory space possible.  The ISA has no I/O instructions or alternative buses for it:  all interaction with hardware devices is via the common address and data bus.  Given any address on the bus, only one device should enable and read/write data from/to the bus; the system is constructed with logic that decodes addresses into mutually-exclusive chip-enable signals.

In this reference system, the address space is partitioned as:

```
$0000 _______________________________________
     |                                       |
     |               BOOTROM                 |
     |                                       |
     |                                       |
$2000|———————————————————————————————————————|
     |         |         |         |         |
     | BANK1.0 | BANK1.1 | BANK1.2 | BANK1.3 |   Software-selectable banks via an
     |         |         |         |         |   8-bit hardware register, e.g.
     |         |         |         |         |
$4000|———————————————————————————————————————|       OPTBNKSEL = 0bCC0BB0AA
     |         |         |         |         |
     | BANK2.0 | BANK2.1 | BANK2.2 | BANK2.3 |   Where bits AA are associated with
     |         |         |         |         |   Bank 1, BB with Bank 2, and CC
     |         |         |         |         |   with Bank 3.  Allows for a variety
$6000|———————————————————————————————————————|   of schemes mixing ROM/RAM in low
     |         |         |         |         |   memory.
     | BANK3.0 | BANK3.1 | BANK3.2 | BANK3.3 |
$7000|———————————————————————————————————————|
     |           Kernel/stack RAM            |
$7800|———————————————————————————————————————|
     |           I/O and peripherals         |   Memory-mapped hardware interfaces
$8000|———————————————————————————————————————|
     |                                       |
     |                                       |
     |               32 KiB RAM              |

     :                                       :

     |                                       |
$FFFF|_______________________________________|
```

The 2 KiB of I/O and peripheral address space is partitioned as follows:

```
$7800 _______________________________________
     |                                       |
     |      Peripheral/expansion slot 1      |  (BASIO subsystem)
$7900|———————————————————————————————————————|
     |                                       |
     |      Peripheral/expansion slot 2      |
$7A00|———————————————————————————————————————|
     |                                       |
     |      Peripheral/expansion slot 3      |
$7B00|———————————————————————————————————————|
     |                                       |
     |      Peripheral/expansion slot 4      |
$7C00|———————————————————————————————————————|
     |                                       |
     |                                       |
     |          Text output display          |
     |                adapter                |
     |                                       |
     |                                       |
     |                                       |
     |                                       |
$7FFF|_______________________________________|
```

The text output display adapter consists primarily of a 40 x 24 character array.  A collection of standard devices (keyboard, bank select, hardware-assisted multiplier) comprising the BASic I/O subsystem (BASIO) can be present in any of the four expansion slots, but will by default be situated in slot 1.

The CPU boots with the program counter (PC) and all four general-purpose registers initialized to `$0000`.  Execution will begin at that address, so situating the boot code at the bottom of memory is obvious.  This inverts the 6502/65C816 scheme where ROM code and boot vectors exist at the top of the address space (zero-page addressing modes more or less mandated that, though).  With RAM placed at the top of the address space and `R2`/`SP` starting as `$0000`, the pre-decrement indirect store-to-memory instruction

```
STO.B  -[SP],R0
```

places the LSB of `R0` at `$FFFF`.  Thus, the stack is situated by default at the top of RAM, building downward.

The 2 KiB of kernel RAM at `$7000` can be setup by the boot code to have a separate kernel stack building down from `$7800`.  The software-switchable banks between that RAM and the boot code could contain ROM or RAM modules, so consider the situation where an 8 KiB RAM module is mapped to BANK3, with the BANK3 low-order select bit associated with address pin A12 on the module:  setting/clearing that bit changes which segment of 4 KiB is accessible at `$6000`…`$6FFF`.  Unique stacks/heaps could be quickly switched with a single change to the bank select:

```
Bank
Select:   0b00......          0b01......                             HM6264
$6000|———————————————————————————————————————|          $0000  ___________________
     |      Kernel       |      User         |           ^    |                   |
     |      Stack/Heap   |      Stack/Heap   |                |   Kernel          |
$7000|———————————————————————————————————————|                |   Stack/Heap      |
                                                        $0FFF |___________________|
                                                        $1000 |                   |
                                                         ^    |   User            |
                                                              |   Stack/Heap      |
                                                        $1FFF |___________________|
```
