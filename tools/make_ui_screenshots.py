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
E = "{ENTER}"
LOGIN = "admin" + E


def book(rtype, name, date="", nights=1, room=""):
    return "1" + str(rtype) + name + E + date + E + str(nights) + E + room + E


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
            if ch == "\u2588":
                d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=PAL[a & 15])
            elif ch == "\u2591":
                mix = tuple((p * 3 + q) // 4 for p, q in zip(PAL[a >> 4 & 7], PAL[a & 15]))
                d.rectangle([x, y, x + CW - 1, y + CH - 1], fill=mix)
            elif ch not in " \x00":
                d.text((x, y), ch, font=font, fill=PAL[a & 15])
    img.save(path)


BASE = (book(1, "Ali Raza", "", 3) + "x" + book(2, "Bilal", "", 2) + "x" +
        book(3, "Sara Khan", "", 8) + "x" + book(2, "Hamza", "14/12/2026", 4) + "x" +
        book(1, "Noor", "20/12/2026", 3, "103") + "x")

SHOTS = [
    ("ui_10_login.png", "", lambda s: "OPERATOR LOGIN" in s["text"], False),
    ("ui_01_main_menu.png", "", lambda s: "MAIN MENU" in s["text"], True),
    ("ui_02_book_form.png", "12Bilal" + E + E + "4" + E, lambda s: "Free rooms:" in s["text"] and "BOOK A ROOM" in s["text"], True),
    ("ui_03_bill.png", book(3, "Sara Khan", "", 8), lambda s: "RESERVATION CONFIRMED" in s["text"], True),
    ("ui_04_room_map.png", BASE, lambda s: "LIVE ROOM MAP" in s["text"] and "Occupied rooms  :  3" in s["text"], True),
    ("ui_05_view_rooms.png", BASE + "3", lambda s: "ALL ROOMS" in s["text"], True),
    ("ui_06_search.png", BASE + "4A" + E, lambda s: "SEARCH GUEST" in s["text"] and "Room 101" in s["text"], True),
    ("ui_07_error.png", book(1, "Ali", "", 3) + "x" + book(1, "Bob", "", 2, "101"), lambda s: "already booked" in s["text"], True),
    ("ui_08_report.png", BASE + "6", lambda s: "HOTEL REPORT" in s["text"], True),
    ("ui_09_calendar.png", BASE + "7", lambda s: "BOOKING CALENDAR" in s["text"] and "Free" in s["text"], True),
    ("ui_11_daily_report.png", BASE + "8", lambda s: "DAILY REPORT" in s["text"], True),
]

if __name__ == "__main__":
    os.makedirs(OUT, exist_ok=True)
    for name, keys, pick, login in SHOTS:
        r = run(EXE, (LOGIN if login else "") + keys)
        scr = [s for s in r["screens"] if pick(s)]
        render((scr or r["screens"])[-1], os.path.join(OUT, name))
        print("wrote", name, "" if scr else "(fallback)")
