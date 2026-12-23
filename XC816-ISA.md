# XC816 ISA

The eXtra Compact 8/16-bit virtual CPU includes:

- An 88b register file:
    - 4 x 16b General-purpose registers, R0…R3
        - R0 is the implicit operand in some addressing modes
        - Conventional aliases:
            - R0 = A:  accumulator
            - R1 = X:  index
            - R2 = SP: stack pointer
            - R3 = L:  subroutine linking
    - 1 x 16b Program counter, PC
    - 1 x 8b Status register, FLAGS
        - Carry
        - Zero
        - Overflow
        - Negative
- 16b address bus
- 8b data bus
- 8b RISC-like ISA:
    - (128) Data movement opcodes
    - (64) Arithmetic opcodes
    - (32) Bitwise logic opcodes
    - (16) Bitshift opcodes
    - (13) Branch opcodes
    - (2) Flag modification opcodes
    - (1) System halt opcode

This project includes two emulators that implement XC816.  One is written in C and should compile and run on most machines.  The other was hand-coded in 845 bytes of 65816 assembly.

## Instruction format

Opcode types are partitioned by the range of zeroes from the MSb down:

| Format     | Type                      |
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

Some instructions operate in 8- or 16-bit mode; in the former only the LSB of a register or memory location is affected.  In instruction discussion below the bit-depth of an instruction is determined by a bit labelled "W."  Mnemonics for 8-bit mode include a `B` suffix (optionally with a dot).

Many instructions include an explicit general-purpose register reference.  The label "DD" is used to denote a destination register index, whereas "XX" is used to denote a second register reference.

A variety of addressing modes exist.  In multi-operand cases, the assembly format generally treats the first operand as a destination and the remainder as a source.

| Example | Mode name | Description |
| :------ | :-------- | :---------- |
| `<OP> RD, #<CONST>` | Immediate | An 8- or 16-bit constant operand value accompanies the opcode byte |
| `<OP> RD, $<CONST>`, `<OP> $<CONST>, RX` | Absolute | The 16-bit constant accompanying the opcode byte is the source/destination address in memory |
| `<OP> RD, $<CONST>+RX`, `<OP> $<CONST>+RD, RX` | Absolute indexed | The 16-bit constant accompanying the opcode byte is a base source/destination address in memory, to which the value in register `RX`/`RD` is added for the operation's effective address |
| `<OP> RD, [RX+#<CONST>]`, `<OP> [RD+#<CONST>], RX`| Indexed indirect | The value of register `RX` plus the unsigned 8-bit constant is treated as an address in memory (source or destination of operation) |
| `<OP> RD, [RX]+` | Post-increment indirect | The value of register `RX` is treated as an address in memory that is incremented after the operation is effected; stack pop |
| `<OP> -[RD], RX` | Pre-decrement indirect | The value of register `RD` is treated as an address in memory that is decremented before the operation is effected; stack push |
| `<OP> RD`     | Unary register | The operation affects a single register |
| `<OP> RD, RX` | Binary register | The operation uses data from two registers |
| `<OP> ±<CONST>` | PC-relative | An 8-bit signed offset to the program counter (PC) accompanies the opcode byte |
| `<OP>` | Implied | No operands needed or an operand is implicit to the instruction |

### Data movement

All data movement instructions follow a common format:  `1WTTTTDD`.

- `W` = 0:8-bit, 1=16-bit mode
- `DD` = destination register index
- `TTTT` = operation code
    - `00TT` = load data into register
    - `01TT` = store data from register
    - `1OXX` = move data register-to-register

Load instructions utilize `LD` as their base :

| Opcode     | Mnemonic                  | Description                                                                                        |
| :--------: | :------------------------ | :------------------------------------------------------------------------------------------------- |
| `110000DD` | `LD      RD, #<IMM16>`    | Load an immediate 16-bit value to register `RD`                                                    |
| `100000DD` | `LD.B    RD, #<IMM8>`     | Load an immediate 8-bit value to the LSB of register `RD`                                          |
| `110001DD` | `LD      RD, $<IMM16>`    | Load the 16-bit value at the given address to register `RD`                                        |
| `100001DD` | `LD.B    RD, $<IMM16>`    | Load the 8-bit value at the given address to the LSB of register `RD`                              |
| `110010XX` | `LD      R0, [RX+<IMM8>]` | Load the 16-bit value at the address in `RX` (plus an 8-bit pos offset) to register `R0`           |
| `100010XX` | `LD.B    R0, [RX+<IMM8>]` | Load the 8-bit value at the address in `RX` (plus an 8-bit pos offset) to the LSB of register `R0` |
| `110011XX` | `LD      R0, [RX]+`       | Load the 16-bit value at the address in `RX` to register `R0` and increment `RX` by 2              |
| `100011XX` | `LD.B    R0, [RX]+`       | Load the 8-bit value at the address in `RX` to the LSB of register `R0` and increment `RX`         |

All `LD` instructions alter the `N-----Z-` status flags.  For the indexed indirect mode, since the implicit destination is `R0` there is very little utility to its acting as the base address.  That particular opcode is instead mapped to an absolute indexed mode that uses `R1` as the index and a 16-bit base address operand.  Likewise, use of `R0` as the address register in post-increment mode is of dubious value and it just replaced.

| Opcode     | Mnemonic                  | Description                                                                                        |
| :--------: | :------------------------ | :------------------------------------------------------------------------------------------------- |
| `11001000` | `LD      R0, $<IMM16>+R1` | Load the 16-bit value at the given address offset by `RX` to register `R0`                         |
| `10001000` | `LD.B    R0, $<IMM16>+R1` | Load the 8-bit value at the address in `RX` (plus an 8-bit pos offset) to the LSB of register `R0` |
| `11001100` | `LD      R0, PC`          | Load the 16-bit program counter (PC) into register `R0`                                            |
| `10001100` | `LD.B    R0, FLAGS`       | Load the 8-bit status flags register into the LSB of register `R0`                                 |

A set of `STO` instructions reverse the directionality of data movement:

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `110100DD` | `STO     RD, #0`          | Store 0x0000 to register `RD`                                                                    |
| `100100DD` | `STO.B   RD, #0`          | Store 0x00 to the LSB of register `RD`                                                           |
| `110101XX` | `STO     $<IMM16>, RX`    | Store the 16-bit value in register `RX`to the given address                                      |
| `100101XX` | `STO.B   $<IMM16>, RX`    | Store the LSB of register `RX` to the given address                                              |
| `110110DD` | `STO     [RD+<IMM8>], R0` | Store the 16-bit value in register `R0` to the address in `RX` (plus an 8-bit pos offset)        |
| `100110DD` | `STO.B   [RD+<IMM8>], R0` | Store the LSB of register `R0` to the address in `RX` (plus an 8-bit pos offset)                 |
| `110111DD` | `STO     -[RD], R0`       | Decrement `RX` by 2 and store the 16-bit value in register `R0` to the resulting address in `RX` |
| `100111DD` | `STO.B   -[RD], R0`       | Decrement `RX` and store the LSB of register `R0` to the resulting address in `RX`               |

None of these instructions affect the status flags.  Just as for the indexed indirect and post-increment `LD` instructions, `R0` as the register operand has little value to the matching `STO` modes:

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `11011000` | `STO     $<IMM16>+R1, R0` | Store the 16-bit value in register `R0` to the given address offset by `RX`                      |
| `10011000` | `STO.B   $<IMM16>+R1, R0` | Store the LSB of register `R0` to the given address offset by `RX`                               |
| `11011100` | `STO     PC, R0`          | Store the 16-bit value in register `R0` to the program counter (PC)                              |
| `10011100` | `STO.B   FLAGS, R0`       | Store the 8-bit value in the LSB of register `R0` to the FLAGS register                          |

The final set of data movement instructions move values between registers themselves:

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `1110XXDD` | `MOV     RD, RX`          | Copy the 16-bit value from `RX` to `RD`                                                          |
| `1010XXDD` | `MOV.B   RD, RX`          | Copy the LSB of the value from `RX` to `RD`, zeroing the MSB of `RD`                             |
| `1111XXDD` | `MOVS    RD, RX`          | Copy the byte-swapped 16-bit value from `RX` to `RD`                                             |
| `1011XXDD` | `MOVK.B  RD, RX`          | Copy the LSB of the value in `RX` to `RD`, retaining the MSB of `RD`                             |

All `MOV` instructions alter the `N-----Z-` status flags.  This has an interesting side-effect for an instruction like `MOV R0, R0`:  the value in `R0` is unaltered but the Z and N flags are set to indicate the value's being zero or negative/positive.  The ISA includes mnemonic aliases indicative of such useful behaviors:  the `MOV R0, R0` canonical form has a pseudo-instruction mnemonic `TST R0`.


### Arithmetic

All arithmetic instructions can include just one register reference and follow a common format:  `01WTTODD`.

- `W` = 0:8-bit, 1=16-bit mode
- `DD` = destination/source register index
- `TTT` = operation code
    - `11T` = compare
    - `TT0` = addition (where `TT` is not `11`)
    - `TT1` = subtraction (where `TT` is not `11`)

All of the arithmetic operations are N-bit binary addition, following the formula

```
I_sum = I_1 + I_2 + C          [1]
```

where `C` is a 1-bit carry-in value (0 or 1).  The result, `I_sum`, either fits the bit-width of `I_1` and `I_2` or will exceed it by a single bit:

```
   |11111111 = I_1
   |00000011 = I_2
 +         0 = C
————————————————————————————
  1|00000010 = I_sum (C = 1)
```

This addition produces a carry-out of 1, and the Carry status flag would be set as a result; if the carry-out is 0, the Carry status flag is cleared.  A 2's-complement integer is negated by adding 1 to the 1's-complement:

```
-(I_2) = ~I_2 + 1                    [2]
```

Starting from the definition of the difference:

```
I_diff = I_1 - I_2                   [3]
```

we substitute Eq. [2] into [3]:

```
I_diff = I_1 + ~I_2 + 1              [4]
```

Eq. [4] has the same form as Eq. [1] if `C=1`.  The XC816 implements subtraction as an addition of the 1's-complement of the subtrahend, with the requirement that the Carry status flag must be set.  Consider `5 - 8`:

```
   |00000101 = I_1          |00000101
 - |00001000 = I_2   =>   + |11110111
                                    1 = C
                        ——————————————————————————————
                           0|11111101 = I_diff (C = 0)
                           
                          -(I_diff) = ~I_diff + 1 = 00000010 + 1 = 00000011
                                    = 3
```

If Carry had been clear (`C=0`) the result would have been `11111100` (or `-4`), implying a borrow.  This yields the rule for chains of addition or subtraction:  when an addition sequence is begun, the Carry flag should be cleared, whereas for subtraction the Carry flag should be set.

An *overflow* condition occurs when the arguments to an addition or subtraction have the same sign bit (bit 15/7) and the sign bit in the result differs.  E.g.

```
   |01111111 = I_1
   |00000011 = I_2
 +         0 = C
————————————————————————————
  0|10000010 = I_sum (C = 0)
  
  Overflow => ~(I_1^I_2)&(I_1^I_sum) = ~(01111100)&(11111101) = (10000011)&(11111101)
               (10000001) & (1000000) = (10000000)
```

Overflow is set:  two positive integers produced a negative integer.  The N status flag would also be set since bit 7 of the addition result was set.  Since the result was non-zero, the Z status flag would be clear.

Comparison is effectively a subtraction (with Carry set) for which the result is discarded but flags are set.

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `011000DD` | `ADC     RD, #<IMM16>`    | Add the 16-bit value (and the Carry flag) to register `RD`                                       |
| `010000DD` | `ADC.B   RD, #<IMM8>`     | Add the 8-bit value (and the Carry flag) to the LSB of register `RD`                             |
| `011001DD` | `SBC     RD, #<IMM16>`    | Subtract the 16-bit value (and the Carry flag) from register `RD`                                |
| `010001DD` | `SBC.B   RD, #<IMM8>`     | Subtract the 8-bit value (and the Carry flag) from the LSB of register `RD`                      |
| `011010XX` | `ADC     R0, RX`          | Add the 16-bit value in `RX` (and the Carry flag) to register `R0`                               |
| `010010XX` | `ADC.B   R0, RX`          | Add the 8-bit value in `RX` (and the Carry flag) to the LSB of register `R0`                     |
| `011011XX` | `SBC     R0, RX`          | Subtract the 16-bit value in `RX` (and the Carry flag) from register `R0`                        |
| `010011XX` | `SBC.B   R0, RX`          | Subtract the 8-bit value in `RX` (and the Carry flag) from the LSB of register `R0`              |
| `011100DD` | `ADD     RD, #1`          | Add 1 (implicit Carry-in of 0) to register `RD`, resulting Carry state discarded                 |
| `010100DD` | `ADD.B   RD, #1`          | Add 1 (implicit Carry-in of 0) to the LSB of register `RD`, resulting Carry state discarded      |
| `011101DD` | `SUB     RD, #1`          | Add ~1 (implicit Carry-in of 1) to register `RD`, resulting Carry state discarded                |
| `010101DD` | `SUB.B   RD, #1`          | Add ~1 (implicit Carry-in of 1) to the LSB of register `RD`, resulting Carry state discarded     |
| `011110XX` | `CMP     RX, #<IMM16>`    | Compare the value in register `RX` to the 16-bit value (effectively `RX - <IMM16>`).             |
| `010110XX` | `CMP.B   RX, #<IMM8>`     | Compare the LSB of register `RX` to the 8-bit value (effectively `RX.LSB - <IMM8>`).             |
| `011111XX` | `CMP     R0, RX`          | Compare the value in register `R0` to that of `RX` (effectively `R0 - RX`).                      |
| `010111XX` | `CMP.B   R0, RX`          | Compare the LSB of register `R0` to the LSB of `RX` (effectively `R0.LSB - RX.LSB`).             |

The use of `ADD` and `SUB` for the constant-of-one instructions indicates their ignoring the state of the Carry flag and not updating it:  they are effectively an increment and decrement instruction and update just the `N------Z-` flags.  Pseudo-instruction aliases `INC` and `DEC` exist for them.  All other arithmetic instructions alter the `NV----ZC` status flags.


### Bitwise logic

All bitwise logic instructions can include just one register reference and follow a common format:  `001WTTDD`.

- `W` = 0:8-bit, 1=16-bit mode
- `DD` = destination/source register index
- `TT` = operation code
    - `00` = NOT
    - `01` = AND
    - `10` = OR
    - `11` = XOR

Unary NOT is the 1's-complement:  it inverts every bit in the destination register.

The binary AND, OR, and XOR implicitly reference R0 as the LHS of the operation and the destination register:  e.g. `R0 = R0 & RX`.  If `RX=R0` then the instruction would be a no-op for AND, OR; for XOR it would set `R0` to zero.  In lieu of these unhelpful actions, the ISA uses the `RX=R0` for immediate mode:  the RHS is a constant value following the opcode in memory.

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `001100DD` | `NOT     RD`              | 1's-complement of register `RD`                                                                  |
| `001000DD` | `NOT.B   RD`              | 1's-complement of LSB of register `RD`                                                           |
| `00110100` | `AND     R0, #<IMM16>`    | Bitwise AND of register `R0` and the 16-bit value                                                |
| `00100100` | `AND.B   R0, #<IMM8>`     | Bitwise AND of LSB of registers `R0` and the 8-bit value                                         |
| `001101XX` | `AND     R0, RX`          | Bitwise AND of register `R0` and `RX`                                                            |
| `001001XX` | `AND.B   R0, RX`          | Bitwise AND of LSB of registers `R0` and `RX`                                                    |
| `00111000` | `OR      R0, #<IMM16>`    | Bitwise OR of register `R0` and the 16-bit value                                                 |
| `00101000` | `OR.B    R0, #<IMM8>`     | Bitwise OR of LSB of registers `R0` and the 8-bit value                                          |
| `001110XX` | `OR      R0, RX`          | Bitwise OR of register `R0` and `RX`                                                             |
| `001010XX` | `OR.B    R0, RX`          | Bitwise OR of LSB of registers `R0` and `RX`                                                     |
| `00111100` | `XOR     R0, #<IMM16>`    | Bitwise XOR of register `R0` and the 16-bit value                                                |
| `00101100` | `XOR.B   R0, #<IMM8>`     | Bitwise XOR of LSB of registers `R0` and the 8-bit value                                         |
| `001111XX` | `XOR     R0, RX`          | Bitwise XOR of register `R0` and `RX`                                                            |
| `001011XX` | `XOR.B   R0, RX`          | Bitwise XOR of LSB of registers `R0` and `RX`                                                    |

All instruction alter the `N-----Z-` status flags.


### Bit rotation

All bit rotation instructions can include just one register reference and follow a common format:  `0001WRDD`.

- `W` = 0:8-bit, 1=16-bit mode
- `DD` = source and destination register index
- `R` = direction of the shift, `0`=left, `1`=right

For a left rotation of bits labeled S through Z and the carry status flag, C:

```
ROL (STUVWXYZ, C)  =   C_out = S <= TUVWXYZ <= C_in   =   TUVWXYZC, S
ROL (10101010, 1)  =   C_out = 1 <= 0101010 <= 1      =   01010101, 1
```

In the opposite direction:

```
ROR (STUVWXYZ, C)  =   C_in => STUVWXY => Z = C_out   =   CSTUVWXY, Z
ROR (10101010, 1)  =      1 => 1010101 => 0 = C_out   =   11010101, 0
```

If the C status flag is cleared prior to a `ROL` or `ROR`, the instruction functions as arithmetic shift left and logical shift right.  E.g.

```
ASL     RX     =>   CLC
                    ROL     RX
```

| Opcode     | Mnemonic                  | Description                                                                                      |
| :--------: | :------------------------ | :----------------------------------------------------------------------------------------------- |
| `000110DD` | `ROL     RD`              | Rotate bits of `RD` left one index, introducing C into bit index 0.                              |
| `000100DD` | `ROL.B   RD`              | Rotate bits of the LSB of `RD` left one index, introducing C into bit index 0.                   |
| `000111DD` | `ROR     RD`              | Rotate bits of `RD` right one index, introducing C into bit index 15.                            |
| `000101DD` | `ROR.B   RD`              | Rotate bits of the LSB of `RD` right one index, introducing C into bit index 7.                  |

All instruction alter the `N-----Z-` status flags.


### Conditional branch

Conditional branch instructions evaluate a given status flag for a desired state and add a signed 8-bit offset to the program counter if the condition is met.  Otherwise execution continues normally.  The instructions follow a common format:  `00001CCC`.

The 3-bit condition codes are associated with status flags as follows:

| Cond code | Status flag | State | Usage
| :-------: | :---------: | :---- | :----------------
|   `000`   |    `Z`      | 1     | Value loaded/moved was zero; result was zero; comparison was equal                              |
|   `001`   |    `C`      | 1     | Add produced carry, sub did not borrow, bit rotated out was set, compare was greater-than-equal |
|   `010`   |    `V`      | 1     | Signed integer add/sub overflowed                                                               |
|   `011`   |    `N`      | 1     | Value loaded/moved or result of operation had MSb set (negative integer)                        |
|   `100`   |    `Z`      | 0     | Value loaded/moved was non-zero; result was non-zero; comparison was not equal                  |
|   `101`   |    `C`      | 0     | Add produced no carry, sub borrowed, bit rotated out was clear, compare was less-than           |
|   `110`   |    `V`      | 0     | Signed integer add/sub did not overflow                                                         |
|   `111`   |    `N`      | 0     | Value loaded/moved or result of operation had MSb clear (positive or zero integer)              |

| Opcode     | Mnemonic                  | Description                             |
| :--------: | :------------------------ | :-------------------------------------- |
| `00001000` | `BR.EQ   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if Z is set.     |
| `00001001` | `BR.CS   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if C is set.     |
| `00001010` | `BR.VS   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if V is set.     |
| `00001011` | `BR.MI   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if N is set.     |
| `00001100` | `BR.NE   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if Z is clear.   |
| `00001101` | `BR.CC   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if C is clear.   |
| `00001110` | `BR.VC   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if V is clear.   |
| `00001111` | `BR.PL   ±<SIMM8>`        | Branch to `PC±<SIMM8>` if N is clear.   |


### Unconditional branch

Unconditional branch instructions redirect execution by altering the program counter.  The instructions follow a common format:  `000001RL`.

- `R` = is the branch relative (1) or absolute (0)
- `L` = should the program counter be stored in R3 (the L register) so execution can return to this location

The linking behavior is used to implement subroutines.  A relative branch uses a signed 8-bit offset relative to the current program counter, whereas an absolute branch includes a 16-bit address operand.

| Opcode     | Mnemonic                  | Description                                           |
| :--------: | :------------------------ | :---------------------------------------------------- |
| `00000100` | `B       $<IMM16>`        | Branch to address `<IMM16>`                           |
| `00000101` | `B.L     $<IMM16>`        | Save PC to `R3` and branch to address `<IMM16>`       |
| `00000110` | `BR      ±<SIMM8>`        | Branch to `PC±<SIMM8>`                                |
| `00000111` | `BR.L    ±<SIMM8>`        | Save PC to `R3` and branch to `PC±<SIMM8>`            |


### Carry flag clear/exchange

The instructions alter the C status flag and follow a common format:  `0000001X`.

| Opcode     | Mnemonic                  | Description                                           |
| :--------: | :------------------------ | :---------------------------------------------------- |
| `00000010` | `CLC`                     | Clear the C status bit (set to 0)                     |
| `00000011` | `XCN`                     | Exchange the C and N status bits                      |

The `XCN` instruction is used to easily transfer the MSb of a value to carry, e.g. in preparation for bit rotations.


### Return from subroutine

The 16-bit value in register `R3` is transferred to the program counter and execution proceeds from that address.  The instruction is `00000001`.

This instruction can also be used to dynamically-calculate an address to which execution should jump.  For example, `R3` could be loaded with an address from a jump table:

```
            ; assume R2 = 0x18
            LD      R0, #JMPTBL     ; base address of jump table
            CLC
            ADC     R0, R2          ; add offset in R2 (0x18 = 24, 12th 16-bit element)
            MOV     R3, R0          ; R3 <- R0
            B       R3              ; Branch to address in R3 (12th address in jump table)
```

It is also useful for indirect jumps:

```
            JMP     (JMPSLOT)  =>   LD      R3, #JMPSLOT
                                    B       R3
```


### Halt

The only remaining opcode is `00000000`.  The `HALT` instruction stops execution.


## Full instruction table

The following table summarizes all 256 instructions in the ISA.

| Opcode (binary) | (hex)            | Bytes | Mnemonic                  | Alternative forms             | Notes    | Cycles |
| :-------------: | :--------------- | ----: | :------------------------ | :---------------------------- | :------- | -----: |
|   `10000000`    | `0x80 0xXX`      |     2 | `LD.B    R0, #<IMM8>`     |                               | 1        |      2 |
|   `10000001`    | `0x81 0xXX`      |     2 | `LD.B    R1, #<IMM8>`     |                               | 1        |      2 |
|   `10000010`    | `0x82 0xXX`      |     2 | `LD.B    R2, #<IMM8>`     |                               | 1        |      2 |
|   `10000011`    | `0x83 0xXX`      |     2 | `LD.B    R3, #<IMM8>`     |                               | 1        |      2 |
|   `11000000`    | `0xC0 0xLL 0xHH` |     3 | `LD      R0, #<IMM16>`    |                               | 1        |      3 |
|   `11000001`    | `0xC1 0xLL 0xHH` |     3 | `LD      R1, #<IMM16>`    |                               | 1        |      3 |
|   `11000010`    | `0xC2 0xLL 0xHH` |     3 | `LD      R2, #<IMM16>`    |                               | 1        |      3 |
|   `11000011`    | `0xC3 0xLL 0xHH` |     3 | `LD      R3, #<IMM16>`    |                               | 1        |      3 |
|   `10000100`    | `0x84 0xLL 0xHH` |     3 | `LD.B    R0, $<IMM16>`    |                               | 1        |      5 |
|   `10000101`    | `0x85 0xLL 0xHH` |     3 | `LD.B    R1, $<IMM16>`    |                               | 1        |      5 |
|   `10000110`    | `0x86 0xLL 0xHH` |     3 | `LD.B    R2, $<IMM16>`    |                               | 1        |      5 |
|   `10000111`    | `0x87 0xLL 0xHH` |     3 | `LD.B    R3, $<IMM16>`    |                               | 1        |      5 |
|   `11000100`    | `0xC4 0xLL 0xHH` |     3 | `LD      R0, $<IMM16>`    |                               | 1        |      6 |
|   `11000101`    | `0xC5 0xLL 0xHH` |     3 | `LD      R1, $<IMM16>`    |                               | 1        |      6 |
|   `11000110`    | `0xC6 0xLL 0xHH` |     3 | `LD      R2, $<IMM16>`    |                               | 1        |      6 |
|   `11000111`    | `0xC7 0xLL 0xHH` |     3 | `LD      R3, $<IMM16>`    |                               | 1        |      6 |

|   `10001000`    | `0x88 0xLL 0xHH` |     3 | `LD.B    R0, $<IMM16>+R1` |                               | 1        |      6 |
|   `10001001`    | `0x89 0xXX`      |     2 | `LD.B    R0, [R1+<IMM8>]` | `LD.B    R0, [R1]`            | 1        |      5 |
|   `10001010`    | `0x8A 0xXX`      |     2 | `LD.B    R0, [R2+<IMM8>]` | `LD.B    R0, [R2]`            | 1        |      5 |
|   `10001011`    | `0x8B 0xXX`      |     2 | `LD.B    R0, [R3+<IMM8>]` | `LD.B    R0, [R3]`            | 1        |      5 |
|   `11001000`    | `0xC8 0xLL 0xHH` |     3 | `LD      R0, $<IMM16>+R1` |                               | 1        |      7 |
|   `11001001`    | `0xC9 0xXX`      |     2 | `LD      R0, [R1+<IMM8>]` | `LD      R0, [R1]`            | 1        |      6 |
|   `11001010`    | `0xCA 0xXX`      |     2 | `LD      R0, [R2+<IMM8>]` | `LD      R0, [R2]`            | 1        |      6 |
|   `11001011`    | `0xCB 0xXX`      |     2 | `LD      R0, [R3+<IMM8>]` | `LD      R0, [R3]`            | 1        |      6 |

|   `10001100`    | `0x8C`           |     1 | `LD.B    R0, FLAGS`       |                               | 2        |      2 |
|   `10001101`    | `0x8D`           |     1 | `LD.B    R0, [R1]+`       |                               | 1        |      4 |
|   `10001110`    | `0x8E`           |     1 | `LD.B    R0, [R2]+`       |                               | 1        |      4 |
|   `10001111`    | `0x8F`           |     1 | `LD.B    R0, [R3]+`       |                               | 1        |      4 |
|   `11001100`    | `0xCC`           |     1 | `LD      R0, PC`          |                               | 2        |      5 |
|   `11001101`    | `0xCD`           |     1 | `LD      R0, [R1]+`       |                               | 1        |      5 |
|   `11001110`    | `0xCE`           |     1 | `LD      R0, [R2]+`       |                               | 1        |      5 |
|   `11001111`    | `0xCF`           |     1 | `LD      R0, [R3]+`       |                               | 1        |      5 |

|   `10010000`    | `0x90`           |     1 | `STO.B   R0, #0`          | `LD.B    R0, #0`, `ZERO.B R0` |          |      2 |
|   `10010001`    | `0x91`           |     1 | `STO.B   R1, #0`          | `LD.B    R1, #0`, `ZERO.B R1` |          |      2 |
|   `10010010`    | `0x92`           |     1 | `STO.B   R2, #0`          | `LD.B    R2, #0`, `ZERO.B R2` |          |      2 |
|   `10010011`    | `0x93`           |     1 | `STO.B   R3, #0`          | `LD.B    R3, #0`, `ZERO.B R3` |          |      2 |
|   `11010000`    | `0xD0`           |     1 | `STO     R0, #0`          | `LD      R0, #0`, `ZERO  R0`  |          |      2 |
|   `11010001`    | `0xD1`           |     1 | `STO     R1, #0`          | `LD      R1, #0`, `ZERO  R1`  |          |      2 |
|   `11010010`    | `0xD2`           |     1 | `STO     R2, #0`          | `LD      R2, #0`, `ZERO  R2`  |          |      2 |
|   `11010011`    | `0xD3`           |     1 | `STO     R3, #0`          | `LD      R3, #0`, `ZERO  R3`  |          |      2 |

|   `10010100`    | `0x94 0xLL 0xHH` |     3 | `STO.B   $<IMM16>, R0`    |                               |          |      5 |
|   `10010101`    | `0x95 0xLL 0xHH` |     3 | `STO.B   $<IMM16>, R1`    |                               |          |      5 |
|   `10010110`    | `0x96 0xLL 0xHH` |     3 | `STO.B   $<IMM16>, R2`    |                               |          |      5 |
|   `10010111`    | `0x97 0xLL 0xHH` |     3 | `STO.B   $<IMM16>, R3`    |                               |          |      5 |
|   `11010100`    | `0xD4 0xLL 0xHH` |     3 | `STO     $<IMM16>, R0`    |                               |          |      6 |
|   `11010101`    | `0xD5 0xLL 0xHH` |     3 | `STO     $<IMM16>, R1`    |                               |          |      6 |
|   `11010110`    | `0xD6 0xLL 0xHH` |     3 | `STO     $<IMM16>, R2`    |                               |          |      6 |
|   `11010111`    | `0xD7 0xLL 0xHH` |     3 | `STO     $<IMM16>, R3`    |                               |          |      6 |

|   `10011000`    | `0x98 0xLL 0xHH` |     3 | `STO.B   $<IMM16>+R1, R0` |                               |          |      6 |
|   `10011001`    | `0x99 0xXX`      |     2 | `STO.B   [R1+<IMM8>], R0` | `STO.B   [R1], R0`            |          |      5 |
|   `10011010`    | `0x9A 0xXX`      |     2 | `STO.B   [R2+<IMM8>], R0` | `STO.B   [R2], R0`            |          |      5 |
|   `10011011`    | `0x9B 0xXX`      |     2 | `STO.B   [R3+<IMM8>], R0` | `STO.B   [R3], R0`            |          |      5 |
|   `11011000`    | `0xD8 0xLL 0xHH` |     3 | `STO     $<IMM16>+R1, R0` |                               |          |      7 |
|   `11011001`    | `0xD9 0xXX`      |     2 | `STO     [R1+<IMM8>], R0` | `STO     [R1], R0`            |          |      6 |
|   `11011010`    | `0xDA 0xXX`      |     2 | `STO     [R2+<IMM8>], R0` | `STO     [R2], R0`            |          |      6 |
|   `11011011`    | `0xDB 0xXX`      |     2 | `STO     [R3+<IMM8>], R0` | `STO     [R3], R0`            |          |      6 |

|   `10011100`    | `0x9C`           |     1 | `STO.B   FLAGS, R0`       |                               | 2        |      4 |
|   `10011101`    | `0x9D`           |     1 | `STO.B   -[R1], R0`       |                               |          |      4 |
|   `10011110`    | `0x9E`           |     1 | `STO.B   -[R2], R0`       |                               |          |      4 |
|   `10011111`    | `0x9F`           |     1 | `STO.B   -[R3], R0`       |                               |          |      4 |
|   `11011100`    | `0xDC`           |     1 | `STO     PC, R0`          |                               | 2        |      5 |
|   `11011101`    | `0xDD`           |     1 | `STO     -[R1], R0`       |                               |          |      5 |
|   `11011110`    | `0xDE`           |     1 | `STO     -[R2], R0`       |                               |          |      5 |
|   `11011111`    | `0xDF`           |     1 | `STO     -[R3], R0`       |                               |          |      5 |

|   `10100000`    | `0xA0`           |     1 | `MOV.B   R0, R0`          | `MOVZ.B  R0, R0`, `CLRH.B R0` | 1, 3, 14 |      2 |
|   `10100001`    | `0xA1`           |     1 | `MOV.B   R1, R0`          | `MOVZ.B  R1, R0`              | 1, 14    |      2 |
|   `10100010`    | `0xA2`           |     1 | `MOV.B   R2, R0`          | `MOVZ.B  R2, R0`              | 1, 14    |      2 |
|   `10100011`    | `0xA3`           |     1 | `MOV.B   R3, R0`          | `MOVZ.B  R3, R0`              | 1, 14    |      2 |
|   `11100000`    | `0xE0`           |     1 | `MOV     R0, R0`          | `TST     R0`                  | 1, 3     |      2 |
|   `11100001`    | `0xE1`           |     1 | `MOV     R1, R0`          |                               | 1        |      2 |
|   `11100010`    | `0xE2`           |     1 | `MOV     R2, R0`          |                               | 1        |      2 |
|   `11100011`    | `0xE3`           |     1 | `MOV     R3, R0`          |                               | 1        |      2 |
|   `10100100`    | `0xA4`           |     1 | `MOV.B   R0, R1`          | `MOVZ.B  R0, R1`              | 1, 14    |      2 |
|   `10100101`    | `0xA5`           |     1 | `MOV.B   R1, R1`          | `MOVZ.B  R1, R1`, `CLRH.B R1` | 1, 3, 14 |      2 |
|   `10100110`    | `0xA6`           |     1 | `MOV.B   R2, R1`          | `MOVZ.B  R2, R1`              | 1, 14    |      2 |
|   `10100111`    | `0xA7`           |     1 | `MOV.B   R3, R1`          | `MOVZ.B  R3, R1`              | 1, 14    |      2 |
|   `11100100`    | `0xE4`           |     1 | `MOV     R0, R1`          |                               | 1        |      2 |
|   `11100101`    | `0xE5`           |     1 | `MOV     R1, R1`          | `TST     R1`                  | 1, 3     |      2 |
|   `11100110`    | `0xE6`           |     1 | `MOV     R2, R1`          |                               | 1        |      2 |
|   `11100111`    | `0xE7`           |     1 | `MOV     R3, R1`          |                               | 1        |      2 |
|   `10101000`    | `0xA8`           |     1 | `MOV.B   R0, R2`          | `MOVZ.B  R0, R2`              | 1, 14    |      2 |
|   `10101001`    | `0xA9`           |     1 | `MOV.B   R1, R2`          | `MOVZ.B  R1, R2`              | 1, 14    |      2 |
|   `10101010`    | `0xAA`           |     1 | `MOV.B   R2, R2`          | `MOVZ.B  R2, R2`, `CLRH.B R2` | 1, 3, 14 |      2 |
|   `10101011`    | `0xAB`           |     1 | `MOV.B   R3, R2`          | `MOVZ.B  R3, R2`              | 1, 14    |      2 |
|   `11101000`    | `0xE8`           |     1 | `MOV     R0, R2`          |                               | 1        |      2 |
|   `11101001`    | `0xE9`           |     1 | `MOV     R1, R2`          |                               | 1        |      2 |
|   `11101010`    | `0xEA`           |     1 | `MOV     R2, R2`          | `TST     R2`                  | 1, 3     |      2 |
|   `11101011`    | `0xEB`           |     1 | `MOV     R3, R2`          |                               | 1        |      2 |
|   `10101100`    | `0xAC`           |     1 | `MOV.B   R0, R3`          | `MOVZ.B  R0, R3`              | 1, 14    |      2 |
|   `10101101`    | `0xAD`           |     1 | `MOV.B   R1, R3`          | `MOVZ.B  R1, R3`              | 1, 14    |      2 |
|   `10101110`    | `0xAE`           |     1 | `MOV.B   R2, R3`          | `MOVZ.B  R2, R3`              | 1, 14    |      2 |
|   `10101111`    | `0xAF`           |     1 | `MOV.B   R3, R3`          | `MOVZ.B  R3, R3`, `CLRH.B R3` | 1, 3, 14 |      2 |
|   `11101100`    | `0xEC`           |     1 | `MOV     R0, R3`          |                               | 1        |      2 |
|   `11101101`    | `0xED`           |     1 | `MOV     R1, R3`          |                               | 1        |      2 |
|   `11101110`    | `0xEE`           |     1 | `MOV     R2, R3`          |                               | 1        |      2 |
|   `11101111`    | `0xEF`           |     1 | `MOV     R3, R3`          | `TST     R3`                  | 1, 3     |      2 |
|   `10110000`    | `0xB0`           |     1 | `MOVK.B  R0, R0`          | `TST.B   R0`                  | 1, 3     |      2 |
|   `10110001`    | `0xB1`           |     1 | `MOVK.B  R1, R0`          |                               | 1        |      2 |
|   `10110010`    | `0xB2`           |     1 | `MOVK.B  R2, R0`          |                               | 1        |      2 |
|   `10110011`    | `0xB3`           |     1 | `MOVK.B  R3, R0`          |                               | 1        |      2 |
|   `11110000`    | `0xF0`           |     1 | `MOVS    R0, R0`          | `SWPB    R0`                  | 1, 3     |      2 |
|   `11110001`    | `0xF1`           |     1 | `MOVS    R1, R0`          |                               | 1        |      2 |
|   `11110010`    | `0xF2`           |     1 | `MOVS    R2, R0`          |                               | 1        |      2 |
|   `11110011`    | `0xF3`           |     1 | `MOVS    R3, R0`          |                               | 1        |      2 |
|   `10110100`    | `0xB4`           |     1 | `MOVK.B  R0, R1`          |                               | 1        |      2 |
|   `10110101`    | `0xB5`           |     1 | `MOVK.B  R1, R1`          | `TST.B   R1`                  | 1, 3     |      2 |
|   `10110110`    | `0xB6`           |     1 | `MOVK.B  R2, R1`          |                               | 1        |      2 |
|   `10110111`    | `0xB7`           |     1 | `MOVK.B  R3, R1`          |                               | 1        |      2 |
|   `11110100`    | `0xF4`           |     1 | `MOVS    R0, R1`          |                               | 1        |      2 |
|   `11110101`    | `0xF5`           |     1 | `MOVS    R1, R1`          | `SWPB    R1`                  | 1, 3     |      2 |
|   `11110110`    | `0xF6`           |     1 | `MOVS    R2, R1`          |                               | 1        |      2 |
|   `11110111`    | `0xF7`           |     1 | `MOVS    R3, R1`          |                               | 1        |      2 |
|   `10111000`    | `0xB8`           |     1 | `MOVK.B  R0, R2`          |                               | 1        |      2 |
|   `10111001`    | `0xB9`           |     1 | `MOVK.B  R1, R2`          |                               | 1        |      2 |
|   `10111010`    | `0xBA`           |     1 | `MOVK.B  R2, R2`          | `TST.B  R2`                   | 1, 3     |      2 |
|   `10111011`    | `0xBB`           |     1 | `MOVK.B  R3, R2`          |                               | 1        |      2 |
|   `11111000`    | `0xF8`           |     1 | `MOVS    R0, R2`          |                               | 1        |      2 |
|   `11111001`    | `0xF9`           |     1 | `MOVS    R1, R2`          |                               | 1        |      2 |
|   `11111010`    | `0xFA`           |     1 | `MOVS    R2, R2`          | `SWPB    R2`                  | 1, 3     |      2 |
|   `11111011`    | `0xFB`           |     1 | `MOVS    R3, R2`          |                               | 1        |      2 |
|   `10111100`    | `0xBC`           |     1 | `MOVK.B  R0, R3`          |                               | 1        |      2 |
|   `10111101`    | `0xBD`           |     1 | `MOVK.B  R1, R3`          |                               | 1        |      2 |
|   `10111110`    | `0xBE`           |     1 | `MOVK.B  R2, R3`          |                               | 1        |      2 |
|   `10111111`    | `0xBF`           |     1 | `MOVK.B  R3, R3`          | `TST.B   R3`                  | 1, 3     |      2 |
|   `11111100`    | `0xFC`           |     1 | `MOVS    R0, R3`          |                               | 1        |      2 |
|   `11111101`    | `0xFD`           |     1 | `MOVS    R1, R3`          |                               | 1        |      2 |
|   `11111110`    | `0xFE`           |     1 | `MOVS    R2, R3`          |                               | 1        |      2 |
|   `11111111`    | `0xFF`           |     1 | `MOVS    R3, R3`          | `SWPB    R3`                  | 1, 3     |      2 |
|   `01000000`    | `0x40 0xXX`      |     2 | `ADC.B   R0, #<IMM8>`     |                               | 4, 6     |      6 |
|   `01000001`    | `0x41 0xXX`      |     2 | `ADC.B   R1, #<IMM8>`     |                               | 4, 6     |      6 |
|   `01000010`    | `0x42 0xXX`      |     2 | `ADC.B   R2, #<IMM8>`     |                               | 4, 6     |      6 |
|   `01000011`    | `0x43 0xXX`      |     2 | `ADC.B   R3, #<IMM8>`     |                               | 4, 6     |      6 |
|   `01100000`    | `0x60 0xLL 0xHH` |     3 | `ADC     R0, #<IMM16>`    |                               | 4, 6     |      7 |
|   `01100001`    | `0x61 0xLL 0xHH` |     3 | `ADC     R1, #<IMM16>`    |                               | 4, 6     |      7 |
|   `01100010`    | `0x62 0xLL 0xHH` |     3 | `ADC     R2, #<IMM16>`    |                               | 4, 6     |      7 |
|   `01100011`    | `0x63 0xLL 0xHH` |     3 | `ADC     R3, #<IMM16>`    |                               | 4, 6     |      7 |
|   `01000100`    | `0x44 0xXX`      |     2 | `SBC.B   R0, #<IMM8>`     |                               | 5, 6     |      6 |
|   `01000101`    | `0x45 0xXX`      |     2 | `SBC.B   R1, #<IMM8>`     |                               | 5, 6     |      6 |
|   `01000110`    | `0x46 0xXX`      |     2 | `SBC.B   R2, #<IMM8>`     |                               | 5, 6     |      6 |
|   `01000111`    | `0x47 0xXX`      |     2 | `SBC.B   R3, #<IMM8>`     |                               | 5, 6     |      6 |
|   `01100100`    | `0x64 0xLL 0xHH` |     3 | `SBC     R0, #<IMM16>`    |                               | 5, 6     |      7 |
|   `01100101`    | `0x65 0xLL 0xHH` |     3 | `SBC     R1, #<IMM16>`    |                               | 5, 6     |      7 |
|   `01100110`    | `0x66 0xLL 0xHH` |     3 | `SBC     R2, #<IMM16>`    |                               | 5, 6     |      7 |
|   `01100111`    | `0x67 0xLL 0xHH` |     3 | `SBC     R3, #<IMM16>`    |                               | 5, 6     |      7 |
|   `01001000`    | `0x48`           |     1 | `ADC.B   R0, R0`          |                               | 4, 6     |      4 |
|   `01001001`    | `0x49`           |     1 | `ADC.B   R0, R1`          |                               | 4, 6     |      4 |
|   `01001010`    | `0x4A`           |     1 | `ADC.B   R0, R2`          |                               | 4, 6     |      4 |
|   `01001011`    | `0x4B`           |     1 | `ADC.B   R0, R3`          |                               | 4, 6     |      4 |
|   `01101000`    | `0x68`           |     1 | `ADC     R0, R0`          |                               | 4, 6     |      5 |
|   `01101001`    | `0x69`           |     1 | `ADC     R0, R1`          |                               | 4, 6     |      5 |
|   `01101010`    | `0x6A`           |     1 | `ADC     R0, R2`          |                               | 4, 6     |      5 |
|   `01101011`    | `0x6B`           |     1 | `ADC     R0, R3`          |                               | 4, 6     |      5 |
|   `01001100`    | `0x4C`           |     1 | `SBC.B   R0, R0`          |                               | 5, 6     |      4 |
|   `01001101`    | `0x4D`           |     1 | `SBC.B   R0, R1`          |                               | 5, 6     |      4 |
|   `01001110`    | `0x4E`           |     1 | `SBC.B   R0, R2`          |                               | 5, 6     |      4 |
|   `01001111`    | `0x4F`           |     1 | `SBC.B   R0, R3`          |                               | 5, 6     |      4 |
|   `01101100`    | `0x6C`           |     1 | `SBC     R0, R0`          |                               | 5, 6     |      5 |
|   `01101101`    | `0x6D`           |     1 | `SBC     R0, R1`          |                               | 5, 6     |      5 |
|   `01101110`    | `0x6E`           |     1 | `SBC     R0, R2`          |                               | 5, 6     |      5 |
|   `01101111`    | `0x6F`           |     1 | `SBC     R0, R3`          |                               | 5, 6     |      5 |
|   `01010000`    | `0x50`           |     1 | `ADD.B   R0, #1`          | `INC.B   R0`                  | 8        |      3 |
|   `01010001`    | `0x51`           |     1 | `ADD.B   R1, #1`          | `INC.B   R1`                  | 8        |      3 |
|   `01010010`    | `0x52`           |     1 | `ADD.B   R2, #1`          | `INC.B   R2`                  | 8        |      3 |
|   `01010011`    | `0x53`           |     1 | `ADD.B   R3, #1`          | `INC.B   R3`                  | 8        |      3 |
|   `01110000`    | `0x70`           |     1 | `ADD     R0, #1`          | `INC     R0`                  | 8        |      3 |
|   `01110001`    | `0x71`           |     1 | `ADD     R1, #1`          | `INC     R1`                  | 8        |      3 |
|   `01110010`    | `0x72`           |     1 | `ADD     R2, #1`          | `INC     R2`                  | 8        |      3 |
|   `01110011`    | `0x73`           |     1 | `ADD     R3, #1`          | `INC     R3`                  | 8        |      3 |
|   `01010100`    | `0x54`           |     1 | `SUB.B   R0, #1`          | `DEC.B   R0`                  | 8        |      3 |
|   `01010101`    | `0x55`           |     1 | `SUB.B   R1, #1`          | `DEC.B   R1`                  | 8        |      3 |
|   `01010110`    | `0x56`           |     1 | `SUB.B   R2, #1`          | `DEC.B   R2`                  | 8        |      3 |
|   `01010111`    | `0x57`           |     1 | `SUB.B   R3, #1`          | `DEC.B   R3`                  | 8        |      3 |
|   `01110100`    | `0x74`           |     1 | `SUB     R0, #1`          | `DEC     R0`                  | 8        |      3 |
|   `01110101`    | `0x75`           |     1 | `SUB     R1, #1`          | `DEC     R1`                  | 8        |      3 |
|   `01110110`    | `0x76`           |     1 | `SUB     R2, #1`          | `DEC     R2`                  | 8        |      3 |
|   `01110111`    | `0x77`           |     1 | `SUB     R3, #1`          | `DEC     R3`                  | 8        |      3 |
|   `01011000`    | `0x58 0xXX`      |     2 | `CMP.B   R0, #<IMM8>`     |                               | 6, 9     |      6 |
|   `01011001`    | `0x59 0xXX`      |     2 | `CMP.B   R1, #<IMM8>`     |                               | 6, 9     |      6 |
|   `01011010`    | `0x5A 0xXX`      |     2 | `CMP.B   R2, #<IMM8>`     |                               | 6, 9     |      6 |
|   `01011011`    | `0x5B 0xXX`      |     2 | `CMP.B   R3, #<IMM8>`     |                               | 6, 9     |      6 |
|   `01111000`    | `0x78 0xLL 0xHH` |     3 | `CMP     R0, #<IMM16>`    |                               | 6, 9     |      7 |
|   `01111001`    | `0x79 0xLL 0xHH` |     3 | `CMP     R1, #<IMM16>`    |                               | 6, 9     |      7 |
|   `01111010`    | `0x7A 0xLL 0xHH` |     3 | `CMP     R2, #<IMM16>`    |                               | 6, 9     |      7 |
|   `01111011`    | `0x7B 0xLL 0xHH` |     3 | `CMP     R3, #<IMM16>`    |                               | 6, 9     |      7 |
|   `01011100`    | `0x5C`           |     1 | `CMP.B   R0, R0`          | `SECZ.B`                      | 6, 9, 16 |      4 |
|   `01011101`    | `0x5D`           |     1 | `CMP.B   R0, R1`          |                               | 6, 9     |      4 |
|   `01011110`    | `0x5E`           |     1 | `CMP.B   R0, R2`          |                               | 6, 9     |      4 |
|   `01011111`    | `0x5F`           |     1 | `CMP.B   R0, R3`          |                               | 6, 9     |      4 |
|   `01111100`    | `0x7C`           |     1 | `CMP     R0, R0`          | `SECZ`                        | 6, 9, 16 |      5 |
|   `01111101`    | `0x7D`           |     1 | `CMP     R0, R1`          |                               | 6, 9     |      5 |
|   `01111110`    | `0x7E`           |     1 | `CMP     R0, R2`          |                               | 6, 9     |      5 |
|   `01111111`    | `0x7F`           |     1 | `CMP     R0, R3`          |                               | 6, 9     |      5 |
|   `00100000`    | `0x20`           |     1 | `NOT.B   R0`              |                               | 8        |      3 |
|   `00100001`    | `0x21`           |     1 | `NOT.B   R1`              |                               | 8        |      3 |
|   `00100010`    | `0x22`           |     1 | `NOT.B   R2`              |                               | 8        |      3 |
|   `00100011`    | `0x23`           |     1 | `NOT.B   R3`              |                               | 8        |      3 |
|   `00110000`    | `0x30`           |     1 | `NOT     R0`              |                               | 8        |      3 |
|   `00110001`    | `0x31`           |     1 | `NOT     R1`              |                               | 8        |      3 |
|   `00110010`    | `0x32`           |     1 | `NOT     R2`              |                               | 8        |      3 |
|   `00110011`    | `0x33`           |     1 | `NOT     R3`              |                               | 8        |      3 |
|   `00100100`    | `0x24 0xXX`      |     2 | `AND.B   R0, #<IMM8>`     |                               | 8        |      5 |
|   `00100101`    | `0x25`           |     1 | `AND.B   R0, R1`          |                               | 8        |      3 |
|   `00100110`    | `0x26`           |     1 | `AND.B   R0, R2`          |                               | 8        |      3 |
|   `00100111`    | `0x27`           |     1 | `AND.B   R0, R3`          |                               | 8        |      3 |
|   `00110100`    | `0x34 0xLL 0xHH` |     3 | `AND     R0, #<IMM16>`    |                               | 8        |      6 |
|   `00110101`    | `0x35`           |     1 | `AND     R0, R1`          |                               | 8        |      3 |
|   `00110110`    | `0x36`           |     1 | `AND     R0, R2`          |                               | 8        |      3 |
|   `00110111`    | `0x37`           |     1 | `AND     R0, R3`          |                               | 8        |      3 |
|   `00101000`    | `0x28 0xXX`      |     2 | `OR.B    R0, #<IMM8>`     |                               | 8        |      5 |
|   `00101001`    | `0x29`           |     1 | `OR.B    R0, R1`          |                               | 8        |      3 |
|   `00101010`    | `0x2A`           |     1 | `OR.B    R0, R2`          |                               | 8        |      3 |
|   `00101011`    | `0x2B`           |     1 | `OR.B    R0, R3`          |                               | 8        |      3 |
|   `00111000`    | `0x38 0xLL 0xHH` |     3 | `OR      R0, #<IMM16>`    |                               | 8        |      6 |
|   `00111001`    | `0x39`           |     1 | `OR      R0, R1`          |                               | 8        |      3 |
|   `00111010`    | `0x3A`           |     1 | `OR      R0, R2`          |                               | 8        |      3 |
|   `00111011`    | `0x3B`           |     1 | `OR      R0, R3`          |                               | 8        |      3 |
|   `00101100`    | `0x2C 0xXX`      |     2 | `XOR.B   R0, #<IMM8>`     |                               | 8        |      5 |
|   `00101101`    | `0x2D`           |     1 | `XOR.B   R0, R1`          |                               | 8        |      3 |
|   `00101110`    | `0x2E`           |     1 | `XOR.B   R0, R2`          |                               | 8        |      3 |
|   `00101111`    | `0x2F`           |     1 | `XOR.B   R0, R3`          |                               | 8        |      3 |
|   `00111100`    | `0x3C 0xLL 0xHH` |     3 | `XOR     R0, #<IMM16>`    |                               | 8        |      6 |
|   `00111101`    | `0x3D`           |     1 | `XOR     R0, R1`          |                               | 8        |      3 |
|   `00111110`    | `0x3E`           |     1 | `XOR     R0, R2`          |                               | 8        |      3 |
|   `00111111`    | `0x3F`           |     1 | `XOR     R0, R3`          |                               | 8        |      3 |
|   `00010000`    | `0x10`           |     1 | `ROL.B   R0`              |                               | 10       |      3 |
|   `00010001`    | `0x11`           |     1 | `ROL.B   R1`              |                               | 10       |      3 |
|   `00010010`    | `0x12`           |     1 | `ROL.B   R2`              |                               | 10       |      3 |
|   `00010011`    | `0x13`           |     1 | `ROL.B   R3`              |                               | 10       |      3 |
|   `00011000`    | `0x18`           |     1 | `ROL     R0`              |                               | 10       |      3 |
|   `00011001`    | `0x19`           |     1 | `ROL     R1`              |                               | 10       |      3 |
|   `00011010`    | `0x1A`           |     1 | `ROL     R2`              |                               | 10       |      3 |
|   `00011011`    | `0x1B`           |     1 | `ROL     R3`              |                               | 10       |      3 |
|   `00010100`    | `0x14`           |     1 | `ROR.B   R0`              |                               | 10       |      3 |
|   `00010101`    | `0x15`           |     1 | `ROR.B   R1`              |                               | 10       |      3 |
|   `00010110`    | `0x16`           |     1 | `ROR.B   R2`              |                               | 10       |      3 |
|   `00010111`    | `0x17`           |     1 | `ROR.B   R3`              |                               | 10       |      3 |
|   `00011100`    | `0x1C`           |     1 | `ROR     R0`              |                               | 10       |      3 |
|   `00011101`    | `0x1D`           |     1 | `ROR     R1`              |                               | 10       |      3 |
|   `00011110`    | `0x1E`           |     1 | `ROR     R2`              |                               | 10       |      3 |
|   `00011111`    | `0x1F`           |     1 | `ROR     R3`              |                               | 10       |      3 |
|   `00001000`    | `0x08 0xXX`      |     2 | `BR.EQ   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001001`    | `0x09 0xXX`      |     2 | `BR.CS   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001010`    | `0x0A 0xXX`      |     2 | `BR.VS   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001011`    | `0x0B 0xXX`      |     2 | `BR.MI   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001100`    | `0x0C 0xXX`      |     2 | `BR.NE   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001101`    | `0x0D 0xXX`      |     2 | `BR.CC   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001110`    | `0x0E 0xXX`      |     2 | `BR.VC   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00001111`    | `0x0F 0xXX`      |     2 | `BR.PL   ±<SIMM8>`        |                               | 11       |    3/4 |
|   `00000110`    | `0x06 0xXX`      |     2 | `BR      ±<SIMM8>`        | `JMR     ±<SIMM8>`            | 11       |      3 |
|   `00000111`    | `0x07 0xXX`      |     2 | `BR.L    ±<SIMM8>`        | `BSR     ±<SIMM8>`            | 11, 13   |      3 |
|   `00000100`    | `0x04 0xLL 0xHH` |     3 | `B       $<IMM16>`        | `JMP     $<IMM16>`            | 12       |      3 |
|   `00000101`    | `0x05 0xLL 0xHH` |     3 | `B.L     $<IMM16>`        | `JSR     $<IMM16>`            | 12, 13   |      3 |
|   `00000010`    | `0x02`           |     1 | `CLC`                     |                               |          |      2 |
|   `00000011`    | `0x03`           |     1 | `XCN`                     |                               | 15       |      2 |
|   `00000001`    | `0x01`           |     1 | `B       R3`              | `RET`, `B  L`                 | 13       |      2 |
|   `00000000`    | `0x00`           |     1 | `HALT`                    |                               |          |      2 |

**Notes**

**[1]** Sets the N and Z flags according to the value loaded into the destination register.

**[2]** The 8- or 16-bit value at the address in R0 is loaded into R0, then the post-increment of R0 increments that value.  Effectively loads `[R0] + 1` into R0.

**[3]** When moving a register value to itself, the N and Z flags will be set.  So a `MOV R0, R0` is a simple way to test a register value for negative, positive, or zero — hence the mnemonic `TST`.

**[4]** The C flag will be added to the destination register, as well; use `CLC` before any non-continued addition.

**[5]** The negated C flag will be subtracted from the destination register, as well; use `SECZ` before any non-continued subtraction.

**[6]** Sets the N, V, Z, and C flags according to the result of the arithmetic operation.

**[7]** With a preceding `SECZ`, a `ADC R0, R0` effectively computes `2(R0) + 1`.

**[8]** Sets the N and Z flags according to the result of the arithmetic or logic operation.

**[9]** Comparison subtracts the second operand from the first operand and discards the result.

**[10]** For bit rotation operations the value of the C flag is shifted into the byte/word and the bit that exits enters the C flag.  E.g. if C=1 and R2=0b01010101, then a `ROR R2` will result in C=1 and R2 = 0b10101010.  The `CLC` and `SECZ` instructions can be used to explicitly set what bit will shift in — with `CLC` the same instruction becomes a logical shift right, yielding C=1 and R2=0b00101010.

**[11]** Relative branching uses a signed 8-bit offset that is added to the PC after the two-byte instruction has been read.  Conditional branches are taken only if the corresponding status bit matches.  E.g. a `BR.EQ` is taken if the Z flag is set; if the Z flag is currently clear then the branch is not taken.

**[12]** Unconditional absolute branching sets the PC to the 16-bit operand.

**[13]** Branch instructions with linking set the R3 (L) register to the value of the PC after the full instruction has been read.  The code to which execution branches can resume execution beyond the original branch instruction by restoring the PC saved in R3 using the `B R3` (or `B L` or `RET`) instruction.

**[14]** The `MOV.B RD, RD` (`MOVZ.B RD, RD`) instruction is not really a no-op:  it zeroes the MSB of register `RD`.  Hence the pseudo-mnemonic, `CLRH.B RD`.

**[15]** The eXchange Negative and Carry bits instruction swaps the two flags in the status register.  This allows an arithmetic shift right to be effected after a value is loaded or moved into a register:  `LD.B R1, #$DE; XCN; ROR.B R1` (0xDE = -34) versus `LD.B R1, #$4E; XCN; ROR.B R1` (0x4E = +78) yields 0xEF (-17) versus 0x27 (+39).

**[16]** The ISA includes a canonical `CLC` instruction, but the `CMP R0, R0` instruction has the side effect of always producing a zero result without the Carry's being borrowed:  `CMP R0, R0` yields Z=1 and C=1.  Instances where Carry would need to be set while Z=0 is preserved for a subsequent conditional are exceedingly rare (I can't think of a single one), so the ISA uses `SECZ`/`SECZ.B` as aliases of `CMP R0, R0`/`CMP.B R0, R0`.

**[17]** The increment/decrement mode of addition/subtraction ignores the Carry flag:  adds/subtracts 1 regardless of Carry.  [8] also implies that the Carry flag is not altered by these instructions.
