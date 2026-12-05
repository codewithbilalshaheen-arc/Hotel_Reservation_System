#!/usr/bin/env python3
"""
Emulator for the TEXT-MODE UI version (HOTEL_UI.EXE).

 * Runs the MZ executable on a real 8086 core (Unicorn).
 * Emulates INT 10h (mode set / cursor), INT 16h AH=0 (keyboard) and INT 21h
   (AH=09 print, AH=4C exit).
 * Every time the program waits for a key, the 80x25 video memory at B800:0000
   is captured -> a list of "screens" the tests can inspect.

Key script tokens:  {UP} {DOWN} {ENTER} {ESC} {BS}  and plain characters.
Requires:  pip install unicorn
"""
import re
import struct
import sys
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR
from unicorn.x86_const import *

TOKENS = {"UP": (0, 0x48), "DOWN": (0, 0x50), "ENTER": (13, 0x1C),
          "ESC": (27, 0x01), "BS": (8, 0x0E)}


def parse_keys(script):
    keys = []
    for m in re.finditer(r"\{(\w+)\}|(.)", script, re.S):
        if m.group(1):
            keys.append(TOKENS[m.group(1)])
        else:
            keys.append((ord(m.group(2)), 0))
    return keys


def read_screen(mu):
    raw = bytes(mu.mem_read(0xB8000, 80 * 25 * 2))
    chars = raw[0::2]
    attrs = raw[1::2]
    lines = [chars[r * 80:(r + 1) * 80].decode("cp437") for r in range(25)]
    return {"text": "\n".join(lines), "chars": chars, "attrs": attrs}


def run(exe_path, script, max_insn=20_000_000):
    data = open(exe_path, "rb").read()
    (_, last, pages, nreloc, hdr_par, _, _, ss, sp, _, ip, cs, reloff, _) = \
        struct.unpack("<14H", data[:28])
    image = data[hdr_par * 16:]
    psp_seg = 0x1000
    load_seg = psp_seg + 0x10

    mu = Uc(UC_ARCH_X86, UC_MODE_16)
    mu.mem_map(0, 0x100000)
    mu.mem_write(load_seg * 16, image)
    for i in range(nreloc):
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

    keys = parse_keys(script)
    st = {"screens": [], "exit": None, "dos_out": [], "cursor": (0, 0), "cursor_hidden": True}

    def blank():
        mu.mem_write(0xB8000, b"\x20\x07" * (80 * 25))

    blank()

    def on_int(uc, intno, _):
        ax = uc.reg_read(UC_X86_REG_AX)
        ah = (ax >> 8) & 0xFF
        if intno == 0x10:
            if ah == 0x00:
                blank()
            elif ah == 0x01:
                cx = uc.reg_read(UC_X86_REG_CX)
                st["cursor_hidden"] = bool(cx & 0x2000)
            elif ah == 0x02:
                dx = uc.reg_read(UC_X86_REG_DX)
                st["cursor"] = ((dx >> 8) & 0xFF, dx & 0xFF)
        elif intno == 0x16 and ah == 0x00:
            st["screens"].append(read_screen(uc))
            if not keys:
                uc.emu_stop()
                return
            asc, scan = keys.pop(0)
            uc.reg_write(UC_X86_REG_AX, (scan << 8) | asc)
        elif intno == 0x21:
            if ah == 0x09:
                a = uc.reg_read(UC_X86_REG_DS) * 16 + uc.reg_read(UC_X86_REG_DX)
                s = b""
                while True:
                    c = bytes(uc.mem_read(a, 1))
                    if c == b"$":
                        break
                    s += c
                    a += 1
                st["dos_out"].append(s.decode("latin1"))
            elif ah == 0x4C:
                st["exit"] = ax & 0xFF
                uc.emu_stop()

    mu.hook_add(UC_HOOK_INTR, on_int)
    err = None
    try:
        mu.emu_start((load_seg + cs) * 16 + ip, 0, count=max_insn)
    except Exception as e:
        err = str(e)
    st["error"] = err
    st["final"] = read_screen(mu)
    st["unused_keys"] = len(keys)
    return st


if __name__ == "__main__":
    r = run(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")
    print(r["screens"][-1]["text"] if r["screens"] else r["final"]["text"])
    print("[exit:", r["exit"], " error:", r["error"], "]")
