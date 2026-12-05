# Viva preparation - likely questions

**Why `mov ax, @data` / `mov ds, ax`?** DOS loads the program with DS pointing at the PSP, not our data. We must load DS ourselves. ES = DS is also needed because MOVSB/STOSB write through ES:DI.

**How does the menu dispatch work?** Key '1'-'6' becomes index 0-5 (`sub al,'1'`), doubled with `shl ax,1` (each table entry is a 2-byte offset), then `call word ptr menuTable[si]` calls the procedure indirectly. This is indirect addressing through a jump table.

**Why does PrintNum use the stack?** Dividing by 10 gives digits from least to most significant. We PUSH each remainder, then POP them, which reverses the order (LIFO).

**Why is revenue 32 bits?** Several bills exceed the 16-bit limit of 65,535. `add revenueLo,ax` then `adc revenueHi,0` carries into the high word. PrintDword divides in two steps (high word first, then remainder:low word) so DIV never overflows.

**Why `mul cx` and what is in DX?** 16-bit MUL gives a 32-bit result in DX:AX. For rate x nights (max 60,000) DX is 0, but the same instruction is safe for larger values.

**How is the discount computed?** If nights >= 7: discount = subtotal / 10 (DIV by 10). Tax = (subtotal - discount) x 5 / 100 (MUL by 5, DIV by 100). Total = subtotal - discount + tax.

**Why does `shl si,cl` need CL?** The 8086 can only shift by 1 with an immediate; larger counts must be in CL. Name slot offset = room index x 16 = SHL by 4.

**What do STC / CLC do in FindVacant / ReadRoomNo?** They set/clear the carry flag, used as a success/failure return value that callers test with JC.

**How does the case-insensitive search work?** MatchPrefix uses LODSB to read each stored character, ToLower converts letters with `or al,20h` (sets bit 5: 'A'=41h -> 'a'=61h), and CMP compares. The first mismatch leaves ZF=0.

**How is the first letter capitalised?** `and al,0DFh` clears bit 5 (lower case -> upper case).

**What do REP MOVSB and REP STOSB do?** MOVSB copies CX bytes from DS:SI to ES:DI (copy guest name); STOSB stores AL into ES:DI CX times (fill the name slot with '$'). CLD makes both go forward.

**Why are registers pushed/popped in every procedure?** So callers can rely on their registers not changing; it also shows stack discipline. Every exit path must POP exactly what was PUSHed (see BookRoom's saved room index).

**Why did the table loop use DEC CX / JZ instead of LOOP?** The loop body is longer than 127 bytes; conditional jumps and LOOP only reach +/-127 bytes.

**Which interrupts are used?** INT 21h: AH=01 read key with echo, 02 print char, 08 read key no echo, 09 print string, 0Ah buffered line input, 4Ch exit. INT 10h AH=06 scroll window (clear screen), AH=02 set cursor.

---

## Extra questions for the text-mode UI version (src/hotel_ui.asm)

**Q: How does your program draw colours and windows without a graphics library?**
A: In 80x25 text mode every screen cell is one WORD in video memory at segment B800h. The low byte is the ASCII/CP437 character and the high byte is the attribute (background*16 + foreground). `PutCh` computes the address `(row*80+col)*2` with MUL/ADD/SHL and stores the word with `mov es:[di], ax`.

**Q: How do you fill a rectangle quickly?**
A: `FillRect` uses `REP STOSW`, which stores AX CX times and advances DI by 2 each time, so one instruction fills a whole row.

**Q: How are the arrow keys read?**
A: BIOS INT 16h, AH=0 returns AL=ASCII and AH=scan code. Arrow keys return AL=0 and a scan code (48h = UP, 50h = DOWN), so `main` checks AL first and then AH.

**Q: How is the shadow made?**
A: `ShadeRect` writes only the attribute byte (`es:[di+1]`, value 08h) so the characters underneath stay visible but dark.

**Q: Where do you use the stack?**
A: Every procedure saves/restores the registers it uses with PUSH/POP; `PutNum` and `PutDword` push each decimal digit (remainders of /10) and pop them to print in the right order.

**Q: How is revenue above 65,535 stored?**
A: As a 32-bit value (two words). `CheckOut` does `add revenueLo, ax` then `adc revenueHi, 0`, and `PutDword` prints DX:AX with two 16-bit DIVs.

**Q: How does the menu call the right procedure?**
A: `menuTable` holds the offsets of the six procedures; the selected index is doubled (SHL) and used in `call word ptr menuTable[si]` (indirect addressing).
