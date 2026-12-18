# XC816

In sixth grade my classroom got an Apple IIgs; in junior high school there were a number of Apple II models available.  I learned Applesoft Basic and 6502 assembly on those machines and the Laser 128EX our family got one Christmas.

The lore behind the Apple II is so extensive that despite my history with those computers, late 2026 is when I first heard of SWEET16.  All pointer and integer arithmetic in 16-bits requires multiple 8-bit 6502 opcodes to implement, and there was a significant-enough amount of it that it was just begging to be factored into subroutines.  Instead, Wozniak set aside 32 bytes of memory to act as "registers" and implemented an inline virtual CPU:  jump to a subroutine in ROM and the bytes following that `JSR` were treated as machine code.  The ROM in every Apple II effectively contained an emulator for a purely-virtual 16-bit processor.

Having spent a fair amount of free time familiarizing myself with ancient CPUs, writing emulators, and inventing my own ISAs, that revelation presented me with an interesting side quest:  could I create a 16-bit ISA and implement an emulator on the WD65C816SXB single-board computer?

## Design goals

First and foremost, the ISA should be compact:  a fair breadth of instruction types and addressing modes in an 8-bit structured opcode format.  Instructions which include data (e.g. immediate mode) will embed operands inline, but the number of such instructions will be minimized.  Despite the ISA's targeting 16-bit, operations at the granularity of a single byte should be present.

A complement of general-purpose registers is desirable, with as much symmetry as possible in their use.  A 16-bit address space is a good fit (with the possibility for banking to make more than 64 KiB available).  Memory-mapped i/o obviates the need for dedicated instructions within the ISA.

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

Opcodes adopt a partitioning scheme whereby the number of leading 0 bits (from the MSB) indicate the class of instruction:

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

Clearly each class has an increasingly smaller complement of opcodes (instructions) available, with data movement being the most flexible of the classes.

### 16- vs. 8-bit

The first four classes all include a single bit that selects operation on 16-bits or 8-bits, with the latter affecting only the least-significant byte (LSB) of a register.  For example:

```
                   ; R0 = 0x1234, R2 = 0xF00F
AND.B  R0, R2      ; 0x34 & 0x0F = 0x04 → R0.LSB
AND    R0, R2      ; 0x1204 & 0xF00F = 0x1004 → R0
```



