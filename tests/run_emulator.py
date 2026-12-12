import struct
import sys
from unicorn import Uc, UC_ARCH_X86, UC_MODE_16, UC_HOOK_INTR
from unicorn.x86_const import *

CLEAR_MARK = "\n<<<CLEAR SCREEN>>>\n"
DEFAULT_DATE = (2026, 12, 10)


def run(exe_path, keys, files=None, date=DEFAULT_DATE, max_insn=400_000_000):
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

    out = []
    keybuf = list(keys.replace("\\r", "\r"))
    vfs = dict(files or {})
    handles = {}
    state = {"exit": None, "next": 5}

    def getkey(uc):
        if not keybuf:
            uc.emu_stop()
            return 0
        return ord(keybuf.pop(0))

    def set_cf(uc, on):
        fl = uc.reg_read(UC_X86_REG_EFLAGS)
        uc.reg_write(UC_X86_REG_EFLAGS, (fl | 1) if on else (fl & ~1))

    def cstr(uc, addr):
        s = b""
        while True:
            c = bytes(uc.mem_read(addr, 1))
            if c == b"\x00":
                return s.decode("latin1").upper()
            s += c
            addr += 1

    def on_int(uc, intno, _):
        ax = uc.reg_read(UC_X86_REG_AX)
        ah = (ax >> 8) & 0xFF
        bx = uc.reg_read(UC_X86_REG_BX)
        cx = uc.reg_read(UC_X86_REG_CX)
        dx = uc.reg_read(UC_X86_REG_DX)
        ds = uc.reg_read(UC_X86_REG_DS)
        if intno == 0x10:
            if ax == 0x0003:
                out.append(CLEAR_MARK)
        elif intno == 0x21:
            if ah == 0x08:
                k = getkey(uc)
                uc.reg_write(UC_X86_REG_AX, (ax & 0xFF00) | k)
            elif ah == 0x02:
                out.append(chr(dx & 0xFF))
            elif ah == 0x09:
                a = ds * 16 + dx
                s = b""
                while True:
                    c = bytes(uc.mem_read(a, 1))
                    if c == b"$":
                        break
                    s += c
                    a += 1
                out.append(s.decode("latin1"))
            elif ah == 0x0A:
                base = ds * 16 + dx
                mx = bytes(uc.mem_read(base, 1))[0]
                typed = b""
                while True:
                    k = getkey(uc)
                    if not keybuf and k == 0:
                        return
                    if k == 13:
                        break
                    if len(typed) < mx - 1:
                        typed += bytes([k])
                        out.append(chr(k))
                uc.mem_write(base + 1, bytes([len(typed)]) + typed + b"\r")
            elif ah == 0x2A:
                uc.reg_write(UC_X86_REG_CX, date[0])
                uc.reg_write(UC_X86_REG_DX, (date[1] << 8) | date[2])
            elif ah == 0x4C:
                state["exit"] = ax & 0xFF
                uc.emu_stop()
            elif ah == 0x3C:
                name = cstr(uc, ds * 16 + dx)
                vfs[name] = b""
                h = state["next"]
                state["next"] += 1
                handles[h] = [name, 0]
                uc.reg_write(UC_X86_REG_AX, h)
                set_cf(uc, False)
            elif ah == 0x3D:
                name = cstr(uc, ds * 16 + dx)
                if name in vfs:
                    h = state["next"]
                    state["next"] += 1
                    handles[h] = [name, 0]
                    uc.reg_write(UC_X86_REG_AX, h)
                    set_cf(uc, False)
                else:
                    uc.reg_write(UC_X86_REG_AX, 2)
                    set_cf(uc, True)
            elif ah == 0x3F:
                name, pos = handles[bx]
                chunk = vfs[name][pos:pos + cx]
                uc.mem_write(ds * 16 + dx, chunk)
                handles[bx][1] += len(chunk)
                uc.reg_write(UC_X86_REG_AX, len(chunk))
                set_cf(uc, False)
            elif ah == 0x40:
                name, pos = handles[bx]
                chunk = bytes(uc.mem_read(ds * 16 + dx, cx))
                vfs[name] = vfs[name][:pos] + chunk + vfs[name][pos + len(chunk):]
                handles[bx][1] += len(chunk)
                uc.reg_write(UC_X86_REG_AX, len(chunk))
                set_cf(uc, False)
            elif ah == 0x3E:
                handles.pop(bx, None)
                set_cf(uc, False)

    mu.hook_add(UC_HOOK_INTR, on_int)
    err = None
    try:
        mu.emu_start((load_seg + cs) * 16 + ip, 0, count=max_insn)
    except Exception as e:
        err = str(e)
    return {"text": "".join(out), "exit": state["exit"], "error": err, "files": vfs,
            "unused": len(keybuf)}


if __name__ == "__main__":
    r = run(sys.argv[1], sys.argv[2] if len(sys.argv) > 2 else "")
    print(r["text"])
    print("[exit:", r["exit"], " error:", r["error"], "]")
