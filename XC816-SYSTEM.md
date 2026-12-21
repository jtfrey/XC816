# XC816 System specifications

```
$0000 _______________________________________
     |                                       |
     |               BOOTROM                 |
     |                                       |
     |                                       |
$2000|———————————————————————————————————————|
     |         |         |         |         |
     | BANK1.0 | BANK1.1 | BANK1.2 | BANK1.3 |
     |         |         |         |         |
     |         |         |         |         |
$4000|———————————————————————————————————————|
     |         |         |         |         |
     | BANK2.0 | BANK2.1 | BANK2.2 | BANK2.3 |
     |         |         |         |         |
     |         |         |         |         |
$6000|———————————————————————————————————————|
     |         |         |         |         |
     | BANK3.0 | BANK3.1 | BANK3.2 | BANK3.3 |
$7000|———————————————————————————————————————|
     |           Kernel/stack RAM            |
$7800|———————————————————————————————————————|
     |           I/O and peripherals         |
$8000|———————————————————————————————————————|
     |                                       |
     |                                       |
     |               32 KiB RAM              |
     :                                       :
     |                                       |
$FFFF|_______________________________________|
```

The I/O and peripherals region is broken into the following sub-regions:

```
$7800 _______________________________________
     |                                       |
     |      Peripheral/expansion slot 1      |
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

## Basic I/O

Expansion slot 1 is occupied by a board that implements a complement of basic i/o and coprocessing mechanisms.  These include:

- Keyboard
- Low-memory ROM/RAM overlay selection
    - Each memory option bank (1…3) can have up to four chips on the memory range
    - The active chip is selected by a 2-bit mask in a register on this device
        - Two mutually-exclusive select lines (01 vs. 10)
        - Four signals via a 2-to-4 decode (00, 01, 10, 11)
    - E.g. install a 4 KiB optional ROM *and* a 4 KiB SRAM in bank 3
        - The kernel/stack low-RAM zone can be expanded from 2 KiB to 6 KiB at software direction
- Hardware-assisted multiply
    - 8-bit x 8-bit => 16-bit
    - 16-bit x 16-bit => 32-bit


- Memory-mapped device @ $PP00…$PPFF (8-bit prefix)
    - $00…$01       Keyboard registers
        - $00       (R-) KBDKEY = NAAAAAAA (New keypress bit | 7-bit ASCII keycode)
        - $01       (R-) KBDKDWN = K0000000 (Key is pressed indicator bit)
        - $01       (-W) KBDACK (clear N bit on KBDKEY)
    - $02           OPTBNKSEL = CC0BB0AA
        - CC = bank select lines for opt bank 3
        - BB = bank select lines for opt bank 2
        - AA = bank select lines for opt bank 1
    - $10…$13       Hardware-assisted 8-bit multiply
        - $10       (-W) MLT8A (latch multiply arg A)
        - $11       (-W) MLT8B (latch multiply arg B; triggers operation)
        - $12       (R-) PRD16L (product, LSB)
        - $13       (R-) PRD16H (product, MSB)
    - $18…$1F       Hardware-assisted 16-bit multiply
        - $18       (-W) MLT16AL (latch multiply arg A, LSB)
        - $19       (-W) MLT16AH (latch multiply arg A, MSB)
        - $1A       (-W) MLT16BL (latch multiply arg B, LSB)
        - $1B       (-W) MLT16BH (latch multiply arg B, MSB; triggers operation)
            - Writing a zero to MLT16BH limits the unit to a 24-bit multiply
            - PRD32H will be zeroed and the result is ready in fewer cycles
        - $1C       (R-) PRD32LL (product, LSB)
        - $1D       (R-) PRD32HL (product, High Low byte)
        - $1E       (R-) PRD32LH (product, Low High byte)
        - $1F       (R-) PRD32HH (product, MSB)
    


### Keyboard

- Valid keycodes
    - 0x00          no keypress latched
    - 0x01…0x7F     KC = control subset + printable ASCII keycodes
        - 0x08      BS (left arrow)
        - 0x09      HT (horizontal tab)
        - 0x0A      LF (down arrow)
        - 0x0B      VT (up arrow)
        - 0x0D      CR (return)
        - 0x15      NAK (right arrow)
        - 0x1B      ESC (escape)
        - 0x7F      DEL (delete)
    - 0x80 + KC     new keypress latched
- Two 8-bit registers in a memory-mapped hardware register page
    - KBDKEY holds last-latched key pressed, of 0x00 if n/a
        - read-only
        - bit-7 indicates a newly-registered keypress; if bit-7 not set and non-zero, the key is still down
    - KBDKDWN/KBDACK
        - on read (KBDKDWN), returns 0b10000000 if a new keypress has been latched
        - on write (KBDACK), clears bit-7 on KBDKEY to indicate the keypress has been handled


## Text display

- 40 x 24 (mimic Apple II)
- ncursesw
    - 80x24 derwin inside 82x26 bordered window
    - wide characters from U+3000, U+FF01…U+FF5E
        - maps 0x20, 0x21…0x7E
- Memory-mapped device @ page $XX00
    - $0000…$03EF       CRAM (Character RAM)
        - $0000…$03BF   40 x 24 character code array
        - $03C0…$03EF   48-character offscreen buffer
    - $03F0…$03FF       16-bytes of control registers
        - $03F0         (RW) MODE = I00BSACE
            - E = enable display (1=on, 0=off)
            - C = cursor enable (1=on, 0=off)
            - A = auto-advance for WCHAR/RCHAR
            - S = auto-scroll for ACURFWD/ACURREV
            - B = auto-clear offscreen buffer on scroll
            - I = invert bit-7 on all characters written into array/COUT
        - $03F1         (RW) COLOR = FFFFBBBB
            - FFFF = 4-bit foreground color index
            - BBBB = 4-bit background color index
        - $03F2         (-W) CTRL = 000SSCCC
            - CCC = various CRAM bulk ops, CCC = BVO
                - O=1:  inverse bit toggled in CRAM region
                - O=0:  clear CRAM region (set to 0x20 w/ inverse MODE applied)
                - V=1:  operation applies to onscreen (Visible) buffer
                - B=1:  operation applies to offscreen Buffer
                - E.g. CCC=000 does nothing, CCC=110 clears the entirety of CRAM
            - SS = scroll CRAM, SS = DE where E=1
                - D=0:  scroll CRAM up one line, copying offscreen line to line 23
                - D=1:  scroll CRAM down one line, copying offscreen line to line 0
            - The CTRL byte is processed from the LSb up by right shift into a flag bit:
                - Flag <= Bit 0 (O)
                    - Select operation applied to char writeback buffer
                        - O=0
                            - WBCHAR <= Constant value (CLRCHAR) w/ inverse MODE applied
                            - No connection to CRAM fetch
                        - O=1
                            - WBCHAR connected to CRAM fetch w/ bit-7 invert
                - Flag <= Bit 1 (V) clear the onscreen buffer?
                - Iterate CRAM for 960 bytes
                    - CRAM fetch
                    - If Flag, WBCHAR written
                - Flag <= Bit 2 (B) clear the offscreen buffer?
                - Iterate CRAM for 40 bytes
                    - CRAM fetch
                    - If Flag, WBCHAR written
                - Flag <= Bit 3 (E) scroll CRAM?
                - If Flag then Flag <= Bit 4 (D), scroll direction
                    - Effect the desired scroll operation
        - $03F3         (RW) CLRCHAR = character used to clear CRAM (default 0x20)
        - $03F4         (R-) WBCHAR = writeback register used to bulk-process CRAM
        - $03F5         (RW) CURX = set cursor X-coordinate, [0,40)
        - $03F6         (RW) CURY = set cursor Y-coordinate, [0,24)
        - $03F7         (RW) FIXTOP = number of fixed lines above scroll region
        - $03F8         (RW) FIXBOT = number of fixed lines below scroll regsion
        - $03F9         (-W) WCHAR = set character at (CURX, CURY), opt. ACURFWD (see MODE)
        - $03F9         (R-) RCHAR = opt. ACURREV (see MODE), read character at (CURX, CURY)
        - $03FA         (-W) ACURFWD = advance cursor, forward direction
            - Increments CURX
            - If CURX == 40, then CURX=0 and increment CURY
                - If CURY == 24 then
                    - If auto-scroll enabled, CURY=23 and trigger scroll up (see MODE)
                    - Else CURY=0 (screen wraparound)
        - $03FB         (-W) ACURREV = advance cursor, reverse direction
            - Decrements CURX
            - If CURX negative, then CURX=39 and decrement CURY
                - If CURY is negative then
                    - If auto-scroll enabled, CURY=0 and triggerscroll down (see MODE)
                    - Else CURX=39, CURY=23 (screen wraparound)


## System memory map

Address map:

```
- $0000…$1FFF           0b000XXXXXXXXXXXXX  BOOTROM (select via /CSBOOTROM)
- $2000…$3FFF           0b001XXXXXXXXXXXXX  Option bank 1 (ROM or RAM, select via /CSMEMOPT1)
- $4000…$5FFF           0b010XXXXXXXXXXXXX  Option bank 2 (ROM or RAM, select via /CSMEMOPT2)
- $6000…$6FFF           0b0110XXXXXXXXXXXX  Option bank 3 (ROM or RAM, select via /CSMEMOPT3)
- $7000…$77FF           0b01110XXXXXXXXXXX  Kernel/stack RAM (select via /CSLORAM)
- $7800…$7BFF           0b011110SSXXXXXXXX  4x hardware expansion peripherals
    - $7800…$78FF       0b01111000XXXXXXXX      slot 1 (select via /CSPRPH1)
    - $7900…$79FF       0b01111001XXXXXXXX      slot 2 (select via /CSPRPH2)
    - $7A00…$7AFF       0b01111010XXXXXXXX      slot 3 (select via /CSPRPH3)
    - $7B00…$7BFF       0b01111011XXXXXXXX      slot 4 (select via /CSPRPH4)
- $7C00…$7FFF           0b011111XXXXXXXXXX  text display adapter (select via /CSPRPHTXT)
- $8000…$FFFF           RAM (max 32768 bytes = 32 KiB) (select via /CSHIMEM et al.)
    - 1 x 32 KiB chip (select via /CSHIMEM32 aliases to /CSHIMEM)
    - 4 x 8 KiB chips
        - $8000…$9FFF   (select via /CSHIMEM8_1)
        - $A000…$BFFF   (select via /CSHIMEM8_2)
        - $C000…$DFFF   (select via /CSHIMEM8_3)
        - $E000…$FFFF   (select via /CSHIMEM8_4)
```

Address decode logic:

```
- 74HC239 (2-to-4 line decoder, active high)
    - Inputs:  A14,A13
    - Outputs: Y0…Y4
        - Y0 => 0bX00  => CSX00
        - Y1 => 0bX01  => CSX01
        - Y2 => 0bX10  => CSX10
        - Y3 => 0bX11  => CSX11
- 74HC238 (3-to-8 line decoder, active high)
    - Inputs:  A10,A9,A8
    - Outputs: Y0…Y7
        - Y0 => 0bx000 => CSXXXXX000
        - Y1 => 0bx001 => CSXXXXX001
        - Y2 => 0bx010 => CSXXXXX010
        - Y3 => 0bx011 => CSXXXXX011
        - Y4 => 0bx100 => CSXXXXX100
        - Y5 => 0bx101 => CSXXXXX101
        - Y6 => 0bx110 => CSXXXXX110
        - Y7 => 0bx111 => CSXXXXX111
- /CSHIMEM = NANDx2(A15,A15)
- CSLOMEM = NORx2(A15,A15)
- /CSBOOTROM = NANDx2(CSLOMEM,CSX00)
- /CSMEMOPT1 = NANDx2(CSLOMEM,CSX01)
- /CSMEMOPT2 = NANDx2(CSLOMEM,CSX10)
- /CSMEMOPT3 = NANDx2(CSLOMEM,CSX11,NORx2(A12,A12),1)
- /CSLORAM = NANDx4(CSLOMEM,CSX11,A12,NORx2(A11,A11))
- CSPRPH = NOR(A15,NANDx4(A14,A13,A12,A11))
- /CSPRPH1 = NANDx2(CSPRPH,CSXXXXX000)
- /CSPRPH2 = NANDx2(CSPRPH,CSXXXXX001)
- /CSPRPH3 = NANDx2(CSPRPH,CSXXXXX010)
- /CSPRPH4 = NANDx2(CSPRPH,CSXXXXX011)
- /CSPRPHTXT = NANDx2(CSPRPH,A10)
- /CSHIMEM  = NANDx2(A15,A15)
    - 32 KiB selectable directly
        - /CSHIMEM32 = /CSHIMEM
    - 4 x 8 KiB selectable reusing CSX00…CSX11 lines
    -    /CSHIMEM8_1 = NANDx2(A15,CSX00)
    -    /CSHIMEM8_2 = NANDx2(A15,CSX01)
    -    /CSHIMEM8_3 = NANDx2(A15,CSX10)
    -    /CSHIMEM8_4 = NANDx2(A15,CSX11)
```
