# Assignment 2 · Register and Memory Operations Analyzer

[Source code](src/register_analyzer.asm) · Windows 11 · SASM · NASM x86-64 · GDB

## A. Project overview

The program writes to different parts of the same register and reads five integers from an array using several addressing modes. It also tests how operand size affects arithmetic flags and how four bitwise operations change a byte. The program saves the results in memory so I can check them in GDB.

## B. Register organization

GDB stops just before it executes the instruction at a breakpoint. At A1, RAX = 100, RBX = 250 and RCX = 500. By A2, AL = 0x3A and DX = 0x1234. Since AL is the low byte of RAX and the upper bytes are all zero, writing 0x3A to AL changes RAX from 100 to 58.

| Full register | Low 32 | Low 16 | Bits 15–8 | Bits 7–0 | Values at A2 (hex, same order) |
|---|---|---|---|---|---|
| RAX | EAX | AX | AH | AL | 3A / 3A / 3A / 00 / 3A |
| RBX | EBX | BX | BH | BL | FA / FA / FA / 00 / FA |
| RCX | ECX | CX | CH | CL | 1F4 / 1F4 / 1F4 / 01 / F4 |
| RDX | EDX | DX | DH | DL | 1234 / 1234 / 1234 / 12 / 34 |

Each row shows how different names refer to parts of a single general-purpose register. These registers can hold either numbers or addresses.

| Stop | Last write | Expected RAX (hex) | Observed RAX (hex) |
|---|---|---|---|
| R0 | RAX | 123456789ABCDEF0 | 123456789ABCDEF0 |
| R1 | AL | 123456789ABCDE55 | 123456789ABCDE55 |
| R2 | AX | 123456789ABC1122 | 123456789ABC1122 |
| R3 | EAX | 00000000AABBCCDD | 00000000AABBCCDD |

At R0, EAX = 9ABCDEF0, AX = DEF0, AH = DE and AL = F0. Writing to AL at R1 changes only the low byte. Writing to AX at R2 changes the low two bytes. At R3, the upper 32 bits of RAX become zero because x86-64 clears them on a write to EAX.

| Register | Role |
|---|---|
| RIP | Points to the next instruction. It advances by the length of each instruction unless a branch or another transfer of control redirects execution. |
| RFLAGS | Holds status and control bits. GDB usually displays the low flags as eflags. |
| RSP | Points to the top of the stack. A 64-bit push decreases it by eight bytes. |
| RBP | Can serve as a stack frame base or a general-purpose register. |
| CS | Code segment selector |
| DS | Default data segment selector |
| SS | Stack segment selector |
| ES | Extra segment selector, historically used for string destinations |

In 64-bit mode, the processor treats the bases of these four segments as zero for ordinary memory accesses. The program leaves the segment selectors unchanged.

I used `info registers rip rsp eflags` at A1 and A2 to compare the instruction address, stack pointer and flags. RIP advances past two MOV instructions, while RSP and the arithmetic flags stay the same. The program saves RBX with a push at the start and restores it with a pop at the end.

![A1](docs/screenshots/01_A1.png)

![A2](docs/screenshots/02_A2.png)

![R0](docs/screenshots/03_R0.png)

![R1](docs/screenshots/04_R1.png)

![R2](docs/screenshots/05_R2.png)

![R3](docs/screenshots/06_R3.png)

## C. Addressing modes

In NASM, the destination comes first. At M0, RAX holds the value 250 copied from RBX. RCX holds 100 and RDX holds 0x1234. These last two values are immediate operands, so the instructions encode the constants directly.

LEA loads the address of numbers into RBX. In the load instructions below, the brackets indicate a memory read. Each dq element takes up eight bytes, so an index of 1 moves the address forward eight bytes. The effective address is base + index × scale + displacement, where the displacement is in bytes.

| Destination | Source | Offset | Expected |
|---|---|---:|---:|
| direct_first | [numbers] via label, RIP-relative encoding | 0 | 10 |
| indirect_first | [rbx] | 0 | 10 |
| indexed_third | [rbx + rcx*8], RCX = 2 | 16 | 30 |
| indexed_fourth | [rbx + rcx*8], RCX = 3 | 24 | 40 |
| second_item | [rbx + 8] | 8 | 20 |
| third_item | [rbx + rcx*8 + 8], RCX = 1 | 16 | 30 |
| fifth_item | [rbx + rcx*8 + 24], RCX = 1 | 32 | 50 |

At M1, `x/5gd &numbers` displays the original array of 10, 20, 30, 40, 50. The command `x/7gd &direct_first` shows the seven saved values in order, **10, 10, 30, 40, 20, 30, 50**. The value 30 appears twice because both 2 × 8 and 1 × 8 + 8 point 16 bytes past the start of the array.

![M0](docs/screenshots/07_M0.png)

![M1](docs/screenshots/08_M1.png)

## D. Processor flags

At each breakpoint, the arithmetic instruction has finished and the program is about to store the result. GDB shows the active flags in `eflags`. The last column lists the result I saw in GDB, followed by the values of ZF, CF, SF and OF in that order.

| Stop | Operation | Expected result | ZF | CF | SF | OF | Actual result and flags |
|---|---|---|---|---|---|---|---|
| F1 | 25 − 25 | RAX = 0 | 1 | 0 | 0 | 0 | 0 (1,0,0,0) |
| F2 | 3 − 5 | AX = 0xFFFE | 0 | 1 | 1 | 0 | 0xFFFE (0,1,1,0) |
| F3 | 127 + 1 | AL = 0x80 | 0 | 0 | 1 | 1 | 0x80 (0,0,1,1) |

ZF is set when the result is zero. SF matches the highest bit of the result for the operand size in use. CF indicates an unsigned carry or borrow, while OF indicates signed overflow. At F2, subtracting 5 from 3 requires a borrow, so CF is set. The result, −2, fits in a signed 16-bit integer, so OF stays clear. At F3, 128 fits in an unsigned byte but exceeds the signed limit of 127. That sets OF and leaves CF clear. Only AL holds the result of this addition. The rest of RAX may still contain bits from earlier instructions.

![F1](docs/screenshots/09_F1.png)

![F2](docs/screenshots/10_F2.png)

![F3](docs/screenshots/11_F3.png)

## E. Bitwise operations

The two input bytes are A = 0x3C (00111100) and B = 0x0F (00001111). Bit 0 is on the right.

| Stop | Operation | A | B | Expected AL | Binary | Set bits | Observed AL |
|---|---|---|---|---|---|---|---|
| B1 | AND | 0x3C | 0x0F | 0x0C | 00001100 | 2, 3 | 0x0C |
| B2 | OR | 0x3C | 0x0F | 0x3F | 00111111 | 0–5 | 0x3F |
| B3 | XOR | 0x3C | 0x0F | 0x33 | 00110011 | 0, 1, 4, 5 | 0x33 |
| B5 | NOT | 0x3C | — | 0xC3 | 11000011 | 0, 1, 6, 7 | 0xC3 |

AND sets a bit when both inputs have a 1 in that position. OR sets it when at least one input has a 1, and XOR sets it when the two bits differ. All three operations clear CF and OF and update ZF and SF based on the result. NOT flips all eight bits and leaves the flags alone.

At END, `x/4bx &and_result` shows **0x0C 0x3F 0x33 0xC3**. Between B4 and B5, AL changes from 0x3C to 0xC3. Its high bit is now 1, yet SF is still clear. The earlier XOR cleared all four flags, and neither MOV nor NOT changed them.

![B1](docs/screenshots/12_B1.png)

![B2](docs/screenshots/13_B2.png)

![B3](docs/screenshots/14_B3.png)

![B4](docs/screenshots/15_B4.png)

![B5](docs/screenshots/16_B5.png)

![END](docs/screenshots/17_END.png)

## F. Compile and run

1. Open src/register_analyzer.asm in SASM on Windows. Select NASM, Intel syntax and x64. Check that NASM uses -f win64 and the MinGW64 linker uses -m64.
2. Build and run the program. It reads no console input and prints nothing, so check the log to confirm that it ran successfully.
3. Set breakpoints on the instructions marked by the corresponding comments. Start the debugger and continue to each breakpoint. Turn off Print before entering commands in the GDB command box.
4. Check the initial values with `x/3gd &value_a`, `x/1bx &byte_data`, `x/1hx &word_data` and `x/2bx &bit_a`. At each breakpoint, compare the register and memory values with the tables above.

## G. Reflection

I found it easy to read too much of RAX in GDB. At F3, adding one to 127 left 0x80 in AL, but AH still held 0xFF from the previous subtraction. Once I looked at AL on its own and checked OF, I could see why the addition overflowed a signed byte. Comparing the writes to AL and EAX also helped me understand which parts of RAX each write changes.

Seeing 30 twice in the saved results helped me understand how the index and displacement work together. Both expressions led to the third element, 16 bytes from the start of the array. I can use the same calculation to step through a buffer eight bytes at a time. To work with individual bits, I’d use AND to isolate a field, OR to enable an option and XOR to toggle it. If I needed to invert a byte and keep the flags from an earlier calculation, I’d use NOT.