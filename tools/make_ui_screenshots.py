#!/usr/bin/env python3
"""Render PNG screenshots of HOTEL_UI.EXE from the real video memory.
Run:  python3 tools/make_ui_screenshots.py     (needs: pip install unicorn pillow)"""
import os
import sys
from PIL import Image, ImageDraw, ImageFont

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, os.path.join(HERE, "..", "tests"))
from run_emulator_ui import run

EXE = os.path.join(HERE, "..", "bin", "HOTEL_UI.EXE")
OUT = os.path.join(HERE, "..", "screenshots")
PAL = [(0, 0, 0), (0, 0, 170), (0, 170, 0), (0, 170, 170), (170, 0, 0), (170, 0, 170),
       (170, 85, 0), (170, 170, 170), (85, 85, 85), (85, 85, 255), (85, 255, 85),
       (85, 255, 255), (255, 85, 85), (255, 85, 255), (255, 255, 85), (255, 255, 255)]
CW, CH = 10, 20
FONTS = ["/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf",
         "C:/Windows/Fonts/consola.ttf", "/Library/Fonts/Menlo.ttc"]


def render(screen, path):
    font = next(ImageFont.truetype(f, 16) for f in FONTS if os.path.exists(f))
    img = Image.new("RGB", (80 * CW, 25 * CH))
    d = ImageDraw.Draw(img)
    lines = screen["text"].split("\n")
    for r in range(25):
        for c in range(80):
            a = screen["attrs"][r * 80 + c]
            x, y = c * CW, r * CH
            d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=PAL[a >> 4 & 7])
            ch = lines[r][c]
            if ch == "\u2588":                       # full block
                d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=PAL[a & 15])
            elif ch == "\u2591":                     # light shade
                d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=PAL[a & 15])
                d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=tuple(
                    (p * 3 + q) // 4 for p, q in zip(PAL[a >> 4 & 7], PAL[a & 15])))
            elif ch not in " \x00":
                d.text((x, y), ch, font=font, fill=PAL[a & 15])
    img.save(path)


SHOTS = [
    ("ui_01_main_menu.png", "", lambda s: "MAIN MENU" in s["text"]),
    ("ui_02_book_form.png", "1" + "2" + "Bilal{ENTER}", lambda s: "Guest name" in s["text"] and "Nights (1-10)" not in s["text"] or "Nights (1-10)" in s["text"]),
    ("ui_03_bill.png", "13Sara Khan{ENTER}8{ENTER}", lambda s: "RESERVATION CONFIRMED" in s["text"]),
    ("ui_04_room_map.png", "11Ali{ENTER}3{ENTER}x12Bilal{ENTER}2{ENTER}x13Sara{ENTER}8{ENTER}x", lambda s: "LIVE ROOM MAP" in s["text"] and "Occupied rooms  :  3" in s["text"]),
    ("ui_05_view_rooms.png", "11Ali{ENTER}3{ENTER}x13Sara{ENTER}8{ENTER}x3", lambda s: "ALL ROOMS" in s["text"]),
    ("ui_06_search.png", "11Ahmed{ENTER}2{ENTER}x4AH{ENTER}", lambda s: "Room 101" in s["text"] and "SEARCH" in s["text"]),
    ("ui_07_error.png", "17", lambda s: "Invalid room type" in s["text"]),
    ("ui_08_report.png", "11Ali{ENTER}3{ENTER}x5101{ENTER}x6", lambda s: "HOTEL REPORT" in s["text"]),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, keys, pick in SHOTS:
        r = run(EXE, keys)
        scr = [s for s in r["screens"] if pick(s)]
        render((scr or r["screens"])[-1] if name != "ui_02_book_form.png" else r["screens"][-1],
               os.path.join(OUT, name))
        print("wrote", name)
