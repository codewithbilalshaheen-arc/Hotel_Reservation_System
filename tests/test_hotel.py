import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from run_emulator import run

EXE = os.path.join(HERE, "..", "bin", "HOTEL.EXE")
R = "\r"
LOGIN = "admin" + R

RESULTS = []


def check(name, cond, detail=""):
    RESULTS.append((name, bool(cond)))
    print(("PASS  " if cond else "FAIL  ") + name + ("" if cond else "   " + detail))


def go(keys, **kw):
    return run(EXE, LOGIN + keys, **kw)


def book(rtype, name, date="", nights=1, room=""):
    return "1" + str(rtype) + name + R + date + R + str(nights) + R + room + R + "x"


def last_screen(r):
    return r["text"].split("<<<CLEAR SCREEN>>>")[-1]


def t_login():
    r = run(EXE, "")
    check("login prompt", "OPERATOR LOGIN" in r["text"])
    r = run(EXE, "bad" + R + "x" + "admin" + R)
    check("wrong password refused, right one accepted", "Wrong password." in r["text"] and "1. Book a room" in last_screen(r))
    r = run(EXE, "a" + R + "x" + "b" + R + "x" + "c" + R + "x")
    check("three failures close the program", "Too many wrong attempts" in r["text"] and r["exit"] == 0)
    check("failed login does not write the data file", "HOTEL.DAT" not in r["files"])
    r = run(EXE, "ad")
    check("password is masked", "ad" not in r["text"].split("Password:")[-1] and "**" in r["text"])


def t_menu():
    r = go("")
    s = last_screen(r)
    check("menu shows ten entries", all(x in s for x in ["1. Book a room", "2. Cancel", "3. View", "4. Search", "5. Check-out", "6. Occupancy", "7. Booking calendar", "8. Daily report", "9. Change password", "0. Exit"]))
    check("menu shows today and occupancy", "Today: 10/12/2026" in s and "Occupied rooms now: 0/20" in s)
    check("fresh start message", "No saved data found" in s)
    r = go("0")
    check("0 exits", r["exit"] == 0 and "Goodbye" in r["text"])
    r = go("q")
    check("invalid menu key ignored", r["exit"] is None)


def t_booking():
    r = go(book(1, "Ali", "", 3))
    t = r["text"]
    check("single booking bill", "Room       : 101 (Single)" in t and "TOTAL DUE  : Rs 6300" in t and "Stay       : 10/12/2026 - 13/12/2026" in t)
    check("occupancy updates", "Occupied rooms now: 1/20" in last_screen(r) and "Reservation confirmed and saved." in last_screen(r))
    r = go(book(3, "Sara Khan", "", 8))
    t = r["text"]
    check("suite with discount", "Subtotal   : Rs 48000" in t and "Discount   : Rs 4800" in t and "Tax (5%)   : Rs 2160" in t and "TOTAL DUE  : Rs 45360" in t)
    r = go(book(2, "Bilal", "", 10))
    check("double 10 nights in room 109", "109 (Double)" in r["text"] and "Rs 33075" in r["text"])
    r = go(book(1, "ali", "", 1))
    check("name capitalised", "Guest      : Ali" in r["text"])
    r = go(book(1, "abcdefghijklmnopqrstuvwxyz", "", 1))
    check("name limited to 24 characters", "Abcdefghijklmnopqrstuvwx" in r["text"] and "Abcdefghijklmnopqrstuvwxy" not in r["text"])
    r = go("11" + R)
    check("empty name cancels", "Action cancelled." in last_screen(r))


def t_rooms_and_dates():
    r = go(book(2, "Omar", "", 2, "112"))
    check("specific room can be chosen", "112 (Double)" in r["text"])
    r = go("11Omar" + R + R + "2" + R + "110" + R + "x")
    check("room of wrong type refused", "not of the chosen type" in r["text"])
    r = go("11Omar" + R + R + "2" + R + "999" + R + "x")
    check("room out of range refused", "invalid room number" in r["text"])
    r = go(book(1, "Ali", "", 3) + book(1, "Bob", "", 2))
    check("automatic choice skips a busy room", "Room       : 102 (Single)" in r["text"])
    r = go(book(1, "Ali", "", 3) + "11Bob" + R + R + "2" + R + "101" + R + "x")
    check("overlapping booking refused", "already booked on those dates" in r["text"])
    r = go(book(1, "Ali", "", 3) + book(1, "Bob", "13/12/2026", 2, "101"))
    check("back-to-back stay allowed", "Stay       : 13/12/2026 - 15/12/2026" in r["text"])
    r = go("11Bob" + R + "01/12/2026" + R + "x")
    check("past date refused", "cannot be in the past" in r["text"])
    r = go("11Bob" + R + "31/02/2027" + R + "x")
    check("impossible date refused", "invalid date" in r["text"])
    r = go(book(1, "Leap", "29/02/2028", 2))
    check("leap day accepted", "29/02/2028 - 02/03/2028" in r["text"])
    r = go(book(1, "Ny", "30/12/2026", 5))
    check("stay across new year", "30/12/2026 - 04/01/2027" in r["text"])
    r = go("11Bob" + R + R + "0" + R + "x")
    check("zero nights refused", "nights must be between 1 and 10" in r["text"])
    r = go("17" + "x")
    check("invalid room type refused", "invalid room type" in r["text"])
    keys = "".join(book(1, "G%d" % i, "", 2) for i in range(8))
    r = go(keys + "11Extra" + R + R + "2" + R + "x")
    check("ninth single refused", "no room of that type is free" in r["text"])
    r = go(keys + book(1, "Later", "12/12/2026", 1))
    check("ninth single free later", "12/12/2026 - 13/12/2026" in r["text"])
    r = go(book(2, "Sara", "20/12/2026", 2))
    check("future booking does not occupy today", "Occupied rooms now: 0/20" in last_screen(r))


def t_view_search():
    r = go(book(1, "Ahmed", "", 2) + book(3, "Zara", "20/12/2026", 4) + "3x")
    scr = [s for s in r["text"].split("<<<CLEAR SCREEN>>>") if "Room  Type" in s][-1]
    check("view rooms lists all 20 rooms", "101  Single" in scr and "120  Suite" in scr and scr.count("Vacant") == 18)
    check("view rooms shows occupied and reserved", "Occupied" in scr and "Ahmed" in scr and "Reserved" in scr and "20/12/2026" in scr)
    r = go(book(1, "Ahmed", "", 2) + book(1, "Ayesha", "", 1) + "4aH" + R + "x")
    scr = [s for s in r["text"].split("<<<CLEAR SCREEN>>>") if "SEARCH RESULTS" in s][-1]
    check("search by prefix", "Ahmed" in scr and "Ayesha" not in scr)
    r = go("4Zz" + R + "x")
    check("search no match", "No guest found" in r["text"])
    r = go("4" + R + "x")
    check("search empty refused", "search text cannot be empty" in r["text"])


def t_cancel_checkout():
    r = go(book(1, "Ali", "", 3) + "2101" + R + "y")
    check("cancel with Y", "Reservation cancelled and saved." in last_screen(r) and "Occupied rooms now: 0/20" in last_screen(r))
    r = go(book(1, "Ali", "", 3) + "2101" + R + "n")
    check("cancel with N keeps booking", "Occupied rooms now: 1/20" in last_screen(r))
    r = go("2101" + R + "x")
    check("cancel empty room", "no reservations" in r["text"])
    r = go(book(1, "First", "", 2, "101") + book(1, "Second", "20/12/2026", 2, "101") + "2101" + R + "n" + "y")
    check("cancel walks through reservations", "Reservation of Second" in r["text"] and "Occupied rooms now: 1/20" in last_screen(r))
    r = go(book(1, "Ali", "", 3) + "5101" + R + "x")
    check("check-out bill and revenue", "TOTAL DUE  : Rs 6300" in r["text"] and "Check-out complete" in last_screen(r))
    r = go(book(1, "Ali", "", 3) + "5101" + R + "x" + "6x")
    check("report after check-out", "Revenue         : Rs 6300" in r["text"] and "Check-outs done : 1" in r["text"])
    r = go("5101" + R + "x")
    check("check-out of empty room refused", "No guest is staying" in r["text"])
    r = go(book(1, "Later", "20/12/2026", 2) + "5101" + R + "x")
    check("future guest cannot check out early", "No guest is staying" in r["text"])
    keys = ""
    for room in ("117", "118", "119"):
        keys += book(3, "S" + room, "", 10, room) + "5" + room + R + "x"
    r = go(keys + "6x")
    check("revenue above 65535", "Rs 170100" in r["text"])


def t_report_calendar():
    r = go(book(1, "Ali", "", 3) + book(2, "Bob", "", 2) + "6x")
    t = r["text"]
    check("occupancy report", "Occupied rooms  : 2 of 20" in t and "Vacant rooms    : 18" in t and "Occupancy       : 10 %" in t)
    r = go(book(1, "Ali", "", 3) + "7")
    scr = last_screen(r)
    check("calendar shows booking", "BOOKING CALENDAR  10/12/2026 - 08/01/2027" in scr and " 101 A#####....." in scr)
    r = go("7n")
    check("calendar next week", "17/12/2026 - 15/01/2027" in last_screen(r))
    r = go("7nph")
    check("calendar previous and home", "10/12/2026 - 08/01/2027" in last_screen(r))
    r = go("7q")
    check("calendar quit", "1. Book a room" in last_screen(r))


def t_persistence():
    r1 = go(book(1, "Ali", "", 3) + book(3, "Sara", "20/12/2026", 4) + "5101" + R + "x")
    f = r1["files"]
    check("HOTEL.DAT written", "HOTEL.DAT" in f and f["HOTEL.DAT"][:4] == b"HRS1")
    r2 = go("6x", files=f)
    check("data reloaded", "Saved reservations loaded" in r2["text"] and "Rs 6300" in r2["text"] and "Reserved later  : 1" in r2["text"])
    bad = bytearray(f["HOTEL.DAT"])
    bad[200] ^= 1
    r3 = go("", files={"HOTEL.DAT": bytes(bad)})
    check("corrupt file detected", "damaged" in last_screen(r3))
    r4 = run(EXE, LOGIN + "0", files=f)
    check("exit saves identical data", r4["files"]["HOTEL.DAT"] == f["HOTEL.DAT"])
    f2 = dict(f)
    r5 = go("9admin" + R + "pw1" + R + "pw1" + R)
    check("password changed", "Operator password changed and saved." in last_screen(r5))
    r6 = run(EXE, "pw1" + R, files=r5["files"])
    check("new password works", "1. Book a room" in last_screen(r6))
    r7 = go("9admin" + R + "a" + R + "b" + R + "x")
    check("password mismatch refused", "passwords do not match" in r7["text"])
    r8 = go("9nope" + R + "x")
    check("wrong current password refused", "Wrong password." in r8["text"])


def t_daily_report():
    r = go(book(1, "Ali", "", 3) + book(2, "Sara", "12/12/2026", 5) + "8x")
    check("daily report confirmation", "RP261210.TXT" in r["text"])
    txt = r["files"]["RP261210.TXT"].decode()
    check("report content", "Occupied rooms      : 1 of 20" in txt and "Rooms reserved later: 1" in txt and "ARRIVALS TODAY\r\nRoom 101  Ali" in txt and "UPCOMING RESERVATIONS\r\nRoom 109  Sara" in txt and "DEPARTURES DUE TODAY\r\n  (none)" in txt)


def main():
    for t in [t_login, t_menu, t_booking, t_rooms_and_dates, t_view_search, t_cancel_checkout, t_report_calendar, t_persistence, t_daily_report]:
        t()
    bad = [n for n, ok in RESULTS if not ok]
    print("\n%d checks, %d failed" % (len(RESULTS), len(bad)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
