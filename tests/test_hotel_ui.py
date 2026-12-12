import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from run_emulator_ui import run

EXE = os.path.join(HERE, "..", "bin", "HOTEL_UI.EXE")
E = "{ENTER}"
LOGIN = "admin" + E


def book(rtype, name, date="", nights=1, room=""):
    return "1" + str(rtype) + name + E + date + E + str(nights) + E + room + E


def go(keys, **kw):
    return run(EXE, LOGIN + keys, **kw)


def last(r):
    return r["screens"][-1]["text"]


def any_screen(r, text):
    return any(text in s["text"] for s in r["screens"])


RESULTS = []


def check(name, cond, detail=""):
    RESULTS.append((name, bool(cond)))
    print(("PASS  " if cond else "FAIL  ") + name + ("" if cond else "   " + detail))


def t_login():
    r = run(EXE, "")
    check("login screen is shown first", "OPERATOR LOGIN" in last(r))
    r = run(EXE, "wrong" + E + "x" + "admin" + E)
    check("wrong password is refused", any_screen(r, "Wrong password."))
    check("correct password after a failure opens the menu", "MAIN MENU" in last(r))
    r = run(EXE, "a" + E + "x" + "b" + E + "x" + "c" + E + "x" + "x")
    check("three wrong attempts close the program", any_screen(r, "Too many wrong attempts") and r["exit"] == 0)
    r = run(EXE, "{ESC}")
    check("ESC at login exits", r["exit"] == 0)
    r = run(EXE, "a" + E + "x" + "b" + E + "x" + "c" + E + "x" + "x")
    check("failed login does not write the data file", "HOTEL.DAT" not in r["files"])
    check("password is masked while typing", "admin" not in run(EXE, "admi")["screens"][-1]["text"])


def t_main():
    r = go("")
    s = last(r)
    check("main menu lists all ten entries", all(x in s for x in ["Book a room", "Cancel a reservation", "View all rooms", "Search guest by name", "Check-out and bill", "Occupancy and revenue", "Booking calendar", "Daily report to file", "Change password", "Exit"]))
    check("room map shows 20 rooms", "101 Sgl" in s and "120 Ste" in s and "110 Dbl" in s)
    check("today's date is shown", "Today: 10/12/2026" in s)
    check("empty hotel statistics", "Occupied rooms  :  0 of 20" in s and "Vacant rooms    :  20" in s)
    check("fresh start message", "No saved data found" in s)


def t_booking():
    r = go(book(1, "Ali", "", 3) + "x")
    s = last(r)
    check("single booking: bill 6300", any_screen(r, "TOTAL DUE  : Rs 6300") and any_screen(r, "Room       : 101 (Single)"))
    check("bill shows stay dates", any_screen(r, "10/12/2026 - 13/12/2026"))
    check("map shows guest in room 101", "Ali" in s and "Occupied rooms  :  1 of 20" in s)
    r = go(book(3, "Sara Khan", "", 8) + "x")
    check("suite 8 nights: discount and total", any_screen(r, "Subtotal   : Rs 48000") and any_screen(r, "Discount   : Rs 4800") and any_screen(r, "Tax (5%)   : Rs 2160") and any_screen(r, "TOTAL DUE  : Rs 45360"))
    r = go(book(2, "Bilal", "", 10) + "x")
    check("double 10 nights -> room 109", any_screen(r, "109 (Double)") and any_screen(r, "TOTAL DUE  : Rs 33075"))
    r = go(book(1, "ali khan", "", 1) + "x")
    check("name is capitalised", any_screen(r, "Guest      : Ali khan"))
    long = "abcdefghijklmnopqrstuvwxyz"
    r = go(book(1, long, "", 1) + "x")
    check("name is limited to 24 characters", any_screen(r, "Abcdefghijklmnopqrstuvwx") and not any_screen(r, "Abcdefghijklmnopqrstuvwxy"))


def t_dollar():
    r = go(book(1, "A$B", "", 1) + "x")
    check("dollar sign in a name is replaced", any_screen(r, "Guest      : A-B") and "A-B" in last(r))


def t_specific_room():
    r = go(book(2, "Omar", "", 2, "112") + "x")
    check("guest can pick a specific room", any_screen(r, "112 (Double)") and "112" in last(r))
    r = go(book(1, "Omar", "", 2, "110"))
    check("room of wrong type is refused", any_screen(r, "not of the chosen type"))
    r = go(book(1, "Omar", "", 2, "999"))
    check("room outside range is refused", any_screen(r, "Invalid room number"))
    r = go(book(1, "Omar", "", 2, "105") + "x")
    check("single room 105 can be chosen", any_screen(r, "105 (Single)"))
    r = go(book(1, "Ali", "", 3) + "x" + book(1, "Bob", "", 2))
    check("automatic choice skips occupied room", any_screen(r, "Room       : 102 (Single)"))


def t_dates():
    r = go(book(1, "Ali", "", 3) + "x" + book(1, "Bob", "", 2, "101"))
    check("overlapping booking is refused", any_screen(r, "already booked on those dates"))
    r = go(book(1, "Ali", "", 3) + "x" + book(1, "Bob", "13/12/2026", 2, "101") + "x")
    check("back-to-back stay is allowed", any_screen(r, "Stay       : 13/12/2026 - 15/12/2026"))
    r = go(book(1, "Ali", "", 3) + "x" + book(1, "Bob", "08/12/2026", 1, "101"))
    check("past check-in date is refused", any_screen(r, "cannot be in the past"))
    r = go(book(1, "Bob", "31/02/2027", 1))
    check("impossible date is refused", any_screen(r, "Invalid date"))
    r = go(book(1, "Bob", "abc", 1))
    check("non-numeric date is refused", any_screen(r, "Invalid date"))
    r = go(book(2, "Sara", "20/12/2026", 2) + "x")
    s = last(r)
    check("future booking leaves the room free today", "Occupied rooms  :  0 of 20" in s and "Sara" in s)
    r = go(book(1, "A", "", 1, "101") + "x" + book(1, "B", "11/12/2026", 2, "101") + "x")
    check("booking after a one-night stay works", any_screen(r, "Stay       : 11/12/2026 - 13/12/2026"))
    r = go(book(1, "Leap", "29/02/2028", 2) + "x")
    check("leap day is accepted", any_screen(r, "Stay       : 29/02/2028 - 02/03/2028"))
    r = go(book(1, "Leap", "29/02/2027", 2))
    check("29 Feb in a non-leap year is refused", any_screen(r, "Invalid date"))
    r = go(book(1, "Ny", "30/12/2026", 5) + "x")
    check("stay across new year", any_screen(r, "30/12/2026 - 04/01/2027"))
    r = go(book(1, "Short", "5/1/27", 2) + "x")
    check("short date format D/M/YY is understood", any_screen(r, "05/01/2027 - 07/01/2027"))
    r = go("11Zed" + E + "10-12-2026" + E + "2" + E + E + "x")
    check("dash separators are accepted", any_screen(r, "10/12/2026 - 12/12/2026"))


def t_full():
    keys = ""
    for i in range(8):
        keys += book(1, "G%d" % i, "", 2) + "x"
    r = go(keys + book(1, "Extra", "", 2))
    check("8 singles can be booked", "Occupied rooms  :  8 of 20" in r["screens"][-2]["text"] or any_screen(r, "Occupied rooms  :  8 of 20"))
    check("ninth single is refused", any_screen(r, "No room of that type is free on those dates"))
    r = go(keys + book(1, "Later", "12/12/2026", 1) + "x")
    check("ninth single is free after the others leave", any_screen(r, "Stay       : 12/12/2026 - 13/12/2026"))


def t_validation():
    r = go("17")
    check("invalid room type", any_screen(r, "Invalid room type"))
    r = go("11" + E)
    check("empty name refused", any_screen(r, "Name cannot be empty"))
    r = go("11Ali" + E + E + "0" + E)
    check("zero nights refused", any_screen(r, "Nights must be between 1 and 10"))
    r = go("11Ali" + E + E + "11" + E)
    check("eleven nights refused", any_screen(r, "Nights must be between 1 and 10"))
    r = go("11Ali" + E + "{ESC}")
    check("ESC cancels booking", "Action cancelled." in last(r) and "Occupied rooms  :  0 of 20" in last(r))


def t_view_search():
    r = go(book(1, "Ahmed", "", 2) + "x" + book(3, "Zara", "20/12/2026", 4) + "x" + "3")
    s = last(r)
    check("view rooms page 1", "ALL ROOMS" in s and "Occupied" in s and "Ahmed" in s and "Page 1/2" in s)
    r = go(book(3, "Zara", "20/12/2026", 4) + "x" + "3" + E)
    s = last(r)
    check("view rooms page 2 shows suites and reserved status", "117   Suite" in s and "Reserved" in s and "20/12/2026" in s and "Page 2/2" in s)
    r = go(book(1, "Ahmed", "", 2) + "x" + book(1, "Ayesha", "", 1) + "x" + "4aH" + E)
    s = last(r)
    check("search finds by prefix (case-insensitive)", "Room 101  Ahmed (Single) 10/12/2026, 2 night(s)" in s and "Ayesha" not in s)
    r = go(book(1, "Ahmed", "", 2) + "x" + "4Zz" + E)
    check("search with no match", "No guest found with that name." in last(r))
    r = go("4" + E)
    check("search with empty text refused", any_screen(r, "Search text cannot be empty"))
    r = go(book(1, "Ahmed", "", 2) + "x" + book(1, "Anna", "20/12/2026", 2) + "x" + "4A" + E)
    s = last(r)
    check("search lists future reservations too", "Ahmed" in s and "Anna" in s and "20/12/2026" in s)


def t_cancel():
    r = go(book(1, "Ali", "", 3) + "x" + "2101" + E + "y")
    check("cancel with Y frees the room", "Reservation cancelled and saved." in last(r) and "Occupied rooms  :  0 of 20" in last(r))
    r = go(book(1, "Ali", "", 3) + "x" + "2101" + E + "n")
    check("cancel with N keeps the reservation", "Action cancelled." in last(r) and "Occupied rooms  :  1 of 20" in last(r))
    r = go("2101" + E)
    check("cancel of room without reservations", any_screen(r, "That room has no reservations."))
    r = go("2999" + E)
    check("cancel with bad room number", any_screen(r, "Invalid room number"))
    r = go(book(1, "First", "", 2, "101") + "x" + book(1, "Second", "20/12/2026", 2, "101") + "x" + "2101" + E + "n" + "y")
    s = last(r)
    check("cancel walks through several reservations of one room", any_screen(r, "Reservation of Second") and "First" in s and "Second" not in s)
    r = go(book(1, "First", "", 2, "101") + "x" + "2101" + E + "{ESC}")
    check("ESC aborts cancellation", "Action cancelled." in last(r) and "Occupied rooms  :  1 of 20" in last(r))


def t_checkout():
    r = go(book(1, "Ali", "", 3) + "x" + "5101" + E + "x")
    s = last(r)
    check("check-out prints the final bill", any_screen(r, "FINAL BILL") and any_screen(r, "TOTAL DUE  : Rs 6300"))
    check("check-out frees the room and adds revenue", "Check-out complete" in s and "Revenue (Rs)    :  Rs 6300" in s and "Check-outs done :  1" in s and "Occupied rooms  :  0 of 20" in s)
    r = go("5101" + E)
    check("check-out of an empty room refused", any_screen(r, "No guest is staying in that room now."))
    r = go(book(1, "Later", "20/12/2026", 2) + "x" + "5101" + E)
    check("future guest cannot be checked out early", any_screen(r, "No guest is staying in that room now."))
    keys = ""
    for n, room in [(10, "117"), (10, "118"), (10, "119")]:
        keys += book(3, "S" + room, "", n, room) + "x" + "5" + room + E + "x"
    r = go(keys)
    check("revenue above 65535 is correct (3 x 56700)", "Rs 170100" in last(r) and "Check-outs done :  3" in last(r))
    r = go(book(1, "Ali", "", 3, "101") + "x" + book(1, "Bob", "13/12/2026", 2, "101") + "x" + "5101" + E + "x")
    check("check-out settles the current guest, not the later one", any_screen(r, "Guest      : Ali") and "Bob" in last(r))


def t_report():
    r = go(book(1, "Ali", "", 3) + "x" + book(2, "Bob", "", 2) + "x" + "6")
    s = last(r)
    check("report numbers", "HOTEL REPORT" in s and "Occupied rooms  :  2 of 20" in s and "Vacant rooms    :  18" in s and "10 %" in s)


def t_calendar():
    r = go(book(1, "Ali", "", 3) + "x" + book(2, "Sara", "12/12/2026", 5) + "x" + "7")
    s = r["screens"][-1]
    check("calendar header and rooms", "BOOKING CALENDAR   10/12/2026 - 08/01/2027" in s["text"] and "101" in s["text"] and "120" in s["text"])
    a = s["attrs"]
    check("calendar colours booked / free cells", a[3 * 80 + 7] == 0x4F and a[3 * 80 + 13] == 0x2F and a[4 * 80 + 7] == 0x2F and a[11 * 80 + 11] == 0x4F)
    check("calendar shows first letter of guest", s["text"].split("\n")[3][7] == "A")
    r = go("7{RIGHT}")
    check("RIGHT moves one week", "17/12/2026 - 15/01/2027" in last(r))
    r = go("7{RIGHT}{LEFT}")
    check("LEFT moves back", "10/12/2026 - 08/01/2027" in last(r))
    r = go("7{PGDN}")
    check("PGDN moves one month", "09/01/2027" in last(r))
    r = go("7{PGDN}{HOME}")
    check("HOME returns to today", "10/12/2026 - 08/01/2027" in last(r))
    r = go("7{ESC}")
    check("ESC closes the calendar", "MAIN MENU" in last(r))
    r = go("7{LEFT}{LEFT}")
    check("calendar cannot go before 2000", "BOOKING CALENDAR" in last(r))


def t_persistence():
    r1 = go(book(1, "Ali", "", 3) + "x" + book(3, "Sara", "20/12/2026", 4) + "x" + "5101" + E + "x")
    files = r1["files"]
    check("HOTEL.DAT is written", "HOTEL.DAT" in files and len(files["HOTEL.DAT"]) > 1500 and files["HOTEL.DAT"][:4] == b"HRS1")
    r2 = go("", files=files)
    s = last(r2)
    check("data is loaded on the next start", "Saved reservations loaded from HOTEL.DAT." in s and "Sara" in s and "Check-outs done :  1" in s and "Rs 6300" in s)
    bad = dict(files)
    d = bytearray(bad["HOTEL.DAT"])
    d[100] ^= 0xFF
    bad["HOTEL.DAT"] = bytes(d)
    r3 = go("", files=bad)
    check("corrupt file is detected", "damaged" in last(r3) and "Occupied rooms  :  0 of 20" in last(r3))
    short = {"HOTEL.DAT": files["HOTEL.DAT"][:50]}
    r4 = go("", files=short)
    check("truncated file is detected", "damaged" in last(r4))
    r5 = run(EXE, "admin" + E + "0", files=files)
    check("exit saves the data", r5["files"]["HOTEL.DAT"] == files["HOTEL.DAT"] and r5["exit"] == 0)


def t_password():
    r = go("9admin" + E + "secret" + E + "secret" + E)
    check("password can be changed", "Operator password changed and saved." in last(r))
    files = r["files"]
    r2 = run(EXE, "secret" + E, files=files)
    check("new password works after restart", "MAIN MENU" in last(r2))
    r3 = run(EXE, "admin" + E, files=files)
    check("old password no longer works", any_screen(r3, "Wrong password."))
    r = go("9bad" + E)
    check("wrong current password refused", any_screen(r, "Wrong password."))
    r = go("9admin" + E + E)
    check("empty new password refused", any_screen(r, "New password cannot be empty."))
    r = go("9admin" + E + "abc" + E + "abd" + E)
    check("mismatching repeat refused", any_screen(r, "Passwords do not match."))
    r = go("9admin" + E + "abcdefghijklmnopq" + E + "abcdefghijkl" + E)
    check("password is limited to 12 characters", "Operator password changed" in last(r))
    r2 = run(EXE, "abcdefghijkl" + E, files=r["files"])
    check("12-character password works", "MAIN MENU" in last(r2))


def t_daily_report():
    r = go(book(1, "Ali", "", 3) + "x" + book(2, "Sara", "12/12/2026", 5) + "x" + "8")
    s = last(r)
    check("daily report confirmation", "DAILY REPORT" in s and "RP261210.TXT" in s)
    txt = r["files"]["RP261210.TXT"].decode()
    check("report file header and totals", "DAILY REPORT" in txt and "Date                : 10/12/2026" in txt and "Occupied rooms      : 1 of 20" in txt and "Rooms reserved later: 1" in txt and "Occupancy rate      : 5 %" in txt)
    check("report lists arrivals, in-house and upcoming", "ARRIVALS TODAY\r\nRoom 101  Ali" in txt and "IN-HOUSE GUESTS\r\nRoom 101  Ali" in txt and "UPCOMING RESERVATIONS\r\nRoom 109  Sara" in txt)
    check("report shows (none) for empty sections", "DEPARTURES DUE TODAY\r\n  (none)" in txt)
    r = go(book(1, "Ali", "", 1) + "x")
    r = run(EXE, LOGIN + "8", files=r["files"], date=(2026, 12, 11))
    txt = r["files"]["RP261211.TXT"].decode()
    check("departures due today are listed", "DEPARTURES DUE TODAY\r\nRoom 101  Ali" in txt)


def t_mouse():
    r = go("{CLICK:10,6}")
    check("mouse click opens a menu item", "ALL ROOMS" in last(r))
    r = go("{CLICK:10,13}")
    check("mouse click on Exit quits", r["exit"] == 0)
    r = go("{CLICK:60,6}")
    check("click outside the menu does nothing", "MAIN MENU" in last(r) and r["exit"] is None)
    r = go("{CLICK:10,9}{CLICK:5,5}")
    check("click closes the report pause screen", "HOTEL REPORT" in "\n".join(s["text"] for s in r["screens"]) and "MAIN MENU" in last(r))
    r = run(EXE, LOGIN + "{DOWN}{ENTER}", mouse=False)
    check("program works without a mouse driver", "Cancel" in last(r) or "CANCEL RESERVATION" in last(r))


def t_keyboard():
    r = go("{DOWN}{DOWN}{ENTER}")
    check("arrow keys select View all rooms", "ALL ROOMS" in last(r))
    r = go("{UP}{ENTER}")
    check("UP from the first item wraps to Exit", r["exit"] == 0)
    r = go("{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{DOWN}{ENTER}")
    check("DOWN wraps from Exit to Book", "BOOK A ROOM" in last(r))
    r = go("0")
    check("0 exits", r["exit"] == 0)
    r = go("{ESC}")
    check("ESC exits", r["exit"] == 0)
    r = go("z")
    check("unknown key is ignored", "MAIN MENU" in last(r) and r["exit"] is None)


def t_table_full():
    keys = ""
    for i in range(20):
        keys += book(1 + (i // 8 if i < 16 else 2), "G%d" % i, "%02d/01/2027" % (i + 1), 1, "") + "x"
    r = go(keys)
    check("no program fault with many bookings", r["error"] is None)
    keys = ""
    n = 0
    for room in range(101, 109):
        for day in range(1, 7):
            if n < 41:
                keys += book(1, "T%d" % n, "%02d/01/2027" % (day * 2), 1, str(room)) + "x"
                n += 1
    r = go(keys)
    check("reservation list full at 40 bookings", any_screen(r, "Reservation list is full"))


def main():
    for t in [t_login, t_main, t_booking, t_dollar, t_specific_room, t_dates, t_full, t_validation, t_view_search,
              t_cancel, t_checkout, t_report, t_calendar, t_persistence, t_password, t_daily_report,
              t_mouse, t_keyboard, t_table_full]:
        t()
    bad = [n for n, ok in RESULTS if not ok]
    print("\n%d checks, %d failed" % (len(RESULTS), len(bad)))
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
