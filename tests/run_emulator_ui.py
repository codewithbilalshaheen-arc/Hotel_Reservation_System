import re
import struct
import sys
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR
from unicorn.x86_const import *

TOKENS = {"UP": (0, 0x48), "DOWN": (0, 0x50), "LEFT": (0, 0x4B), "RIGHT": (0, 0x4D),
          "PGUP": (0, 0x49), "PGDN": (0, 0x51), "HOME": (0, 0x47),
          "ENTER": (13, 0x1C), "ESC": (27, 0x01), "BS": (8, 0x0E)}

DEFAULT_DATE = (2026, 12, 10)


def parse_keys(script):
    items = []
    for m in re.finditer(r"\{CLICK:(\d+),(\d+)\}|\{(\w+)\}|(.)", script, re.S):
        if m.group(1):
            items.append(("click", int(m.group(1)), int(m.group(2))))
        elif m.group(3):
            items.append(("key",) + TOKENS[m.group(3)])
        else:
            items.append(("key", ord(m.group(4)), 0))
    return items


def read_screen(mu):
    raw = bytes(mu.mem_read(0xB8000, 80 * 25 * 2))
    chars = raw[0::2]
    attrs = raw[1::2]
    lines = [chars[r * 80:(r + 1) * 80].decode("cp437") for r in range(25)]
    return {"text": "\n".join(lines), "chars": chars, "attrs": attrs}


def run(exe_path, script, files=None, date=DEFAULT_DATE, mouse=True, max_insn=400_000_000):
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

    items = parse_keys(script)
    vfs = dict(files or {})
    handles = {}
    st = {"screens": [], "exit": None, "dos_out": [], "cursor": (0, 0), "cursor_hidden": True,
          "captured": False, "pressed": False, "mouse_calls": []}
    next_handle = [5]

    def blank():
        mu.mem_write(0xB8000, b"\x20\x07" * (80 * 25))

    blank()

    def set_flag(uc, mask, on):
        fl = uc.reg_read(UC_X86_REG_EFLAGS)
        fl = (fl | mask) if on else (fl & ~mask)
        uc.reg_write(UC_X86_REG_EFLAGS, fl)

    def cstr(uc, addr):
        s = b""
        while True:
            c = bytes(uc.mem_read(addr, 1))
            if c == b"\x00":
                return s.decode("latin1").upper()
            s += c
            addr += 1

    def capture(uc):
        if not st["captured"]:
            st["screens"].append(read_screen(uc))
            st["captured"] = True

    def on_int(uc, intno, _):
        ax = uc.reg_read(UC_X86_REG_AX)
        ah = (ax >> 8) & 0xFF
        bx = uc.reg_read(UC_X86_REG_BX)
        cx = uc.reg_read(UC_X86_REG_CX)
        dx = uc.reg_read(UC_X86_REG_DX)
        ds = uc.reg_read(UC_X86_REG_DS)
        if intno == 0x10:
            if ah == 0x00:
                blank()
            elif ah == 0x01:
                st["cursor_hidden"] = bool(cx & 0x2000)
            elif ah == 0x02:
                st["cursor"] = ((dx >> 8) & 0xFF, dx & 0xFF)
        elif intno == 0x16:
            if ah == 0x00:
                capture(uc)
                if not items or items[0][0] != "key":
                    uc.emu_stop()
                    return
                it = items.pop(0)
                st["captured"] = False
                uc.reg_write(UC_X86_REG_AX, (it[2] << 8) | it[1])
            elif ah == 0x01:
                capture(uc)
                if not items:
                    uc.emu_stop()
                    return
                if items[0][0] == "key":
                    set_flag(uc, 0x40, False)
                    uc.reg_write(UC_X86_REG_AX, (items[0][2] << 8) | items[0][1])
                else:
                    set_flag(uc, 0x40, True)
        elif intno == 0x33:
            if ah == 0x00 and (ax & 0xFF) == 0:
                uc.reg_write(UC_X86_REG_AX, 0xFFFF)
                uc.reg_write(UC_X86_REG_BX, 2)
            elif (ax & 0xFF) == 3:
                if items and items[0][0] == "click":
                    if not st["pressed"]:
                        st["pressed"] = True
                        st["captured"] = False
                        uc.reg_write(UC_X86_REG_BX, 1)
                        uc.reg_write(UC_X86_REG_CX, items[0][1] * 8 + 3)
                        uc.reg_write(UC_X86_REG_DX, items[0][2] * 8 + 3)
                    else:
                        st["pressed"] = False
                        items.pop(0)
                        st["captured"] = False
                        uc.reg_write(UC_X86_REG_BX, 0)
                else:
                    uc.reg_write(UC_X86_REG_BX, 0)
        elif intno == 0x21:
            if ah == 0x09:
                a = ds * 16 + dx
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
            elif ah == 0x2A:
                uc.reg_write(UC_X86_REG_CX, date[0])
                uc.reg_write(UC_X86_REG_DX, (date[1] << 8) | date[2])
            elif ah == 0x35:
                if mouse:
                    uc.reg_write(UC_X86_REG_ES, 0x2000)
                    uc.reg_write(UC_X86_REG_BX, 0x10)
                else:
                    uc.reg_write(UC_X86_REG_ES, 0)
                    uc.reg_write(UC_X86_REG_BX, 0)
            elif ah == 0x3C:
                name = cstr(uc, ds * 16 + dx)
                vfs[name] = b""
                h = next_handle[0]
                next_handle[0] += 1
                handles[h] = [name, 0]
                uc.reg_write(UC_X86_REG_AX, h)
                set_flag(uc, 1, False)
            elif ah == 0x3D:
                name = cstr(uc, ds * 16 + dx)
                if name in vfs:
                    h = next_handle[0]
                    next_handle[0] += 1
                    handles[h] = [name, 0]
                    uc.reg_write(UC_X86_REG_AX, h)
                    set_flag(uc, 1, False)
                else:
                    uc.reg_write(UC_X86_REG_AX, 2)
                    set_flag(uc, 1, True)
            elif ah == 0x3F:
                name, pos = handles[bx]
                chunk = vfs[name][pos:pos + cx]
                uc.mem_write(ds * 16 + dx, chunk)
                handles[bx][1] += len(chunk)
                uc.reg_write(UC_X86_REG_AX, len(chunk))
                set_flag(uc, 1, False)
            elif ah == 0x40:
                name, pos = handles[bx]
                chunk = bytes(uc.mem_read(ds * 16 + dx, cx))
                vfs[name] = vfs[name][:pos] + chunk + vfs[name][pos + len(chunk):]
                handles[bx][1] += len(chunk)
                uc.reg_write(UC_X86_REG_AX, len(chunk))
                set_flag(uc, 1, False)
            elif ah == 0x3E:
                handles.pop(bx, None)
                set_flag(uc, 1, False)

    mu.hook_add(UC_HOOK_INTR, on_int)
    err = None
    try:
        mu.emu_start((load_seg + cs) * 16 + ip, 0, count=max_insn)
    except Exception as e:
        err = str(e)
    st["error"] = err
    st["final"] = read_screen(mu)
    st["unused_keys"] = len(items)
    st["files"] = vfs
    return st


if __name__ == "__main__":
    r = run(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")
    print(r["screens"][-1]["text"] if r["screens"] else r["final"]["text"])
    print("[exit:", r["exit"], " error:", r["error"], "]")
