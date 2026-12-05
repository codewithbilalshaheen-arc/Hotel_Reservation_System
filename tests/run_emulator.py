#!/usr/bin/env python3
"""
Tiny DOS emulator used to TEST hotel.exe automatically (no DOSBox needed).

 * Loads the MZ executable, applies relocations, runs it on a real 8086 CPU
   core (Unicorn engine, 16-bit mode).
 * Emulates only the services the program uses:
       INT 21h AH=01 (read char+echo)   AH=02 (print char)
       INT 21h AH=08 (read char)        AH=09 (print string)
       INT 21h AH=0A (buffered input)   AH=4C (exit)
       INT 10h AH=06 (clear)            AH=02 (cursor)
 * Keystrokes come from a script string; screen output is returned as text.

Usage:  python3 run_emulator.py hotel.exe "scripted keys"   (\\r = Enter)
Requires:  pip install unicorn
"""
import struct
import sys
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR, UC_HOOK_CODE
from unicorn.x86_const import *

CLEAR_MARK = "\n<<<CLEAR SCREEN>>>\n"


def run(exe_path, keys, max_insn=5_000_000):
    data = open(exe_path, "rb").read()
    (_, last, pages, nreloc, hdr_par, _, _, ss, sp, _, ip, cs, reloff, _) = \
        struct.unpack("<14H", data[:28])
    image = data[hdr_par * 16:]
    psp_seg = 0x1000
    load_seg = psp_seg + 0x10

    mu = Uc(UC_ARCH_X86, UC_MODE_16)
    mu.mem_map(0, 0x100000)
    mu.mem_write(load_seg * 16, image)
    for i in range(nreloc):                       # apply segment relocations
        off, seg = struct.unpack("<2H", data[reloff + 4 * i: reloff + 4 * i + 4])
        addr = (load_seg + seg) * 16 + off
        val = struct.unpack("<H", bytes(mu.mem_read(addr, 2)))[0]
        mu.mem_write(addr, struct.pack("<H", (val + load_seg) & 0xFFFF))

    mu.reg_write(UC_X86_REG_CS, load_seg + cs)
    mu.reg_write(UC_X86_REG_IP, ip)
    mu.reg_write(UC_X86_REG_SS, load_seg + ss)
    mu.reg_write(UC_X86_REG_SP, sp)
    mu.reg_write(UC_X86_REG_DS, psp_seg)
    mu.reg_write(UC_X86_REG_ES, psp_seg)

    out = []
    keybuf = list(keys.replace("\\r", "\r"))
    state = {"done": False, "count": 0}

    def getkey():
        if not keybuf:
            state["done"] = True      # script exhausted -> stop emulation
            mu.emu_stop()
            return 0
        return ord(keybuf.pop(0))

    def echo(ch):
        out.append(chr(ch))

    def on_int(uc, intno, _):
        ax = uc.reg_read(UC_X86_REG_AX)
        ah = (ax >> 8) & 0xFF
        ds = uc.reg_read(UC_X86_REG_DS)
        dx = uc.reg_read(UC_X86_REG_DX)
        if intno == 0x21:
            if ah == 0x01:
                k = getkey(); echo(k)
                uc.reg_write(UC_X86_REG_AX, (ax & 0xFF00) | k)
            elif ah == 0x08:
                k = getkey()
                uc.reg_write(UC_X86_REG_AX, (ax & 0xFF00) | k)
            elif ah == 0x02:
                echo(dx & 0xFF)
            elif ah == 0x09:
                a = ds * 16 + dx
                s = b""
                while True:
                    c = bytes(uc.mem_read(a, 1))
                    if c == b"$":
                        break
                    s += c; a += 1
                out.append(s.decode("latin1"))
            elif ah == 0x0A:
                a = ds * 16 + dx
                mx = bytes(uc.mem_read(a, 1))[0]
                line = []
                while True:
                    k = getkey()
                    if state["done"]:
                        return
                    if k == 13:
                        echo(13); break
                    if len(line) < mx - 1:
                        line.append(k); echo(k)
                uc.mem_write(a + 1, bytes([len(line)]))
                uc.mem_write(a + 2, bytes(line) + b"\r")
            elif ah == 0x4C:
                state["done"] = True
                state["exit"] = ax & 0xFF
                uc.emu_stop()
        elif intno == 0x10:
            if ah == 0x06:
                out.append(CLEAR_MARK)

    mu.hook_add(UC_HOOK_INTR, on_int)
    try:
        mu.emu_start((load_seg + cs) * 16 + ip, 0, count=max_insn)
    except Exception as e:                      # surface CPU faults clearly
        out.append(f"\n[EMULATOR ERROR: {e}]\n")
    text = "".join(out).replace("\r\n", "\n").replace("\r", "")
    return text, state.get("exit")


if __name__ == "__main__":
    txt, code = run(sys.argv[1], sys.argv[2])
    print(txt)
    print("[exit code:", code, "]")
