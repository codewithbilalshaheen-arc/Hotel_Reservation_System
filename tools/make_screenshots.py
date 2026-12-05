#!/usr/bin/env python3
"""Runs a demo session on the emulator and renders DOS-style screenshots (PNG)
from the REAL program output. Requires: pip install unicorn pillow"""
import os, sys
sys.path.insert(0, os.path.join(os.path.dirname(__file__), "..", "tests"))
from run_emulator import run, CLEAR_MARK
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(__file__), "..")
OUT = os.path.join(ROOT, "screenshots")
EXE = os.path.join(ROOT, "bin", "HOTEL.EXE")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"

SESSION = ("1" "3" "Sara Khan\\r" "8\\r" "x"      # screen 1  book suite, 8 nights
           "1" "1" "Ali\\r" "3\\r" "x"            # screen 2  book single, 3 nights
           "1" "2" "Bilal\\r" "10\\r" "x"         # screen 3  book double, 10 nights
           "1" "1" "Hamza\\r" "2\\r" "x"          # screen 4
           "3" "x"                                # screen 5  view rooms
           "4" "sa\\r" "x"                        # screen 6  search
           "5" "109\\r" "x"                       # screen 7  check-out
           "6" "x"                                # screen 8  report
           "0")

def render(lines, title, path):
    f = ImageFont.truetype(FONT, 16)
    cw, ch = 10, 20
    cols = max(80, max(len(l) for l in lines))
    W, H = cols * cw + 24, len(lines) * ch + 24 + 30
    img = Image.new("RGB", (W, H), (0, 0, 0))
    d = ImageDraw.Draw(img)
    d.rectangle([0, 0, W, 28], fill=(60, 60, 60))
    d.text((10, 5), title, font=ImageFont.truetype(FONT, 14), fill=(230, 230, 230))
    for i, l in enumerate(lines):
        d.text((12, 40 + i * ch), l, font=f, fill=(190, 190, 190))
    img.save(path)

text, _ = run(EXE, SESSION)
screens = text.split(CLEAR_MARK)[1:]
names = {0: "02_book_suite_discount", 1: "03_book_single", 2: "04_book_double",
         4: "05_view_rooms", 5: "06_search_guest", 6: "07_checkout_bill", 7: "08_report"}

def trim(lines):
    while lines and not lines[-1].strip():
        lines.pop()
    return lines

TITLE = "HOTEL.EXE - DOSBox 8086 emulation"
for idx, scr in enumerate(screens):
    lines = scr.split("\n")
    cut = [i for i, l in enumerate(lines) if "Enter your choice" in l][0]
    if idx == 0:                       # first screen also gives the main-menu picture
        render(trim(lines[1:cut + 1]), TITLE, os.path.join(OUT, "01_main_menu.png"))
        print("saved 01_main_menu")
    if idx in names:
        render(trim(lines[cut:]), TITLE, os.path.join(OUT, names[idx] + ".png"))
        print("saved", names[idx])
