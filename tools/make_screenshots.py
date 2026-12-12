import os
import sys
from PIL import Image, ImageDraw, ImageFont

ROOT = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..")
sys.path.insert(0, os.path.join(ROOT, "tests"))
from run_emulator import run, CLEAR_MARK

OUT = os.path.join(ROOT, "screenshots")
EXE = os.path.join(ROOT, "bin", "HOTEL.EXE")
FONT = "/usr/share/fonts/truetype/dejavu/DejaVuSansMono.ttf"
R = "\r"
TITLE = "HOTEL.EXE - DOSBox 8086 emulation"


def book(rtype, name, date="", nights=1, room=""):
    return "1" + str(rtype) + name + R + date + R + str(nights) + R + room + R + "x"


SESSION = ("admin" + R +
           book(3, "Sara Khan", "", 8) +
           book(1, "Ali", "", 3) +
           book(2, "Bilal", "", 10) +
           book(2, "Hamza", "14/12/2026", 2) +
           "3x" +
           "4sa" + R + "x" +
           "5109" + R + "x" +
           "6x" +
           "7" + "q" +
           "8x" +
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


def trim(lines):
    lines = [l.rstrip("\r") for l in lines]
    while lines and not lines[-1].strip():
        lines.pop()
    while lines and not lines[0].strip():
        lines.pop(0)
    return lines


def find(screens, marker, nth=-1):
    hits = [s for s in screens if marker in s]
    return trim(hits[nth].split("\n"))


if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    screens = run(EXE, SESSION)["text"].split(CLEAR_MARK)
    wanted = [
        ("01_main_menu", "Your choice (0-9)", 1),
        ("02_book_suite_discount", "Sara Khan", 0),
        ("03_book_single", "Ali", 0),
        ("04_book_double", "Bilal", 0),
        ("05_view_rooms", "Room  Type", -1),
        ("06_search_guest", "SEARCH RESULTS", -1),
        ("07_checkout_bill", "Room       : 109", -1),
        ("08_report", "OCCUPANCY AND REVENUE", -1),
        ("09_calendar", "BOOKING CALENDAR", 0),
        ("10_daily_report", "Daily report written", -1),
    ]
    for name, marker, nth in wanted:
        hits = [s for s in screens if marker in s]
        if name == "02_book_suite_discount":
            hits = [s for s in hits if "TOTAL DUE" in s and "45360" in s]
        if name == "03_book_single":
            hits = [s for s in hits if "TOTAL DUE" in s and "6300" in s]
        if name == "04_book_double":
            hits = [s for s in hits if "TOTAL DUE" in s and "33075" in s]
        if name == "07_checkout_bill":
            hits = [s for s in hits if "TOTAL DUE" in s]
        lines = trim(hits[nth].split("\n"))
        render(lines, TITLE, os.path.join(OUT, name + ".png"))
        print("saved", name)
