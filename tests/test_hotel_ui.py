#!/usr/bin/env python3
"""
Automated tests for HOTEL_UI.EXE (text-mode interface).
Run:  python3 tests/test_hotel_ui.py
Each scenario sends keys ({UP} {DOWN} {ENTER} {ESC} {BS} + characters) and checks
that some screen the program displayed contains the expected text.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from run_emulator_ui import run

EXE = os.path.join(os.path.dirname(__file__), "..", "bin", "HOTEL_UI.EXE")
E = "{ENTER}"

# name: (keys, [texts that must appear on some screen], [texts that must NOT appear on the last screen])
SCENARIOS = {
    "main screen draws menu, map and status": (
        "0", ["MAIN MENU", "LIVE ROOM MAP", "HOTEL STATUS", "Occupied rooms  :  0 of 10", "FREE"], []),
    "arrow keys move the selection (screen colours)": (
        "{DOWN}{DOWN}{UP}0", ["MAIN MENU"], []),
    "book single, 3 nights (no discount)": (
        "11ali" + E + "3" + E + "x0",
        ["RESERVATION CONFIRMED", "Guest      :", "Ali", "101 (Single)", "Rs 6000", "Rs 300", "Rs 6300"], []),
    "book suite, 8 nights (10% discount)": (
        "13sara khan" + E + "8" + E + "x0",
        ["109 (Suite)", "Rs 48000", "Rs 4800  (10% for 7+ nights)", "Rs 2160", "Rs 45360"], []),
    "book double, 10 nights": (
        "12bilal" + E + "10" + E + "x0", ["105 (Double)", "Rs 35000", "Rs 33075"], []),
    "booking updates the live room map and status": (
        "11ali" + E + "3" + E + "x0", ["Occupied rooms  :  1 of 10", "Reservation confirmed"], []),
    "invalid menu key is ignored": ("9x0", ["MAIN MENU"], []),
    "invalid room type": ("17x0", ["Invalid room type"], []),
    "invalid nights (0 and 11)": (
        "11ali" + E + "0" + E + "x" + "11ali" + E + "11" + E + "x0", ["Nights must be between 1 and 10"], []),
    "empty name rejected": ("11" + E + "x0", ["Name cannot be empty"], []),
    "ESC cancels a form": ("1{ESC}0", ["Action cancelled"], []),
    "BACKSPACE edits the name": (
        "11alix{BS}{BS}{BS}i" + E + "2" + E + "x0", ["Ai", "Rs 4200"], []),
    "all singles full -> 5th booking refused": (
        "11a" + E + "1" + E + "x" + "11b" + E + "1" + E + "x" + "11c" + E + "1" + E + "x"
        + "11d" + E + "1" + E + "x" + "11e" + E + "1" + E + "x0",
        ["Sorry, no vacant room of that type"], []),
    "view rooms table": (
        "11ali" + E + "3" + E + "x3x0",
        ["ALL ROOMS", "101   Single  2000   Occupied   3       Ali", "102   Single  2000   Vacant     -"], []),
    "search is case-insensitive prefix": (
        "11Ahmed" + E + "2" + E + "x" + "11bilal" + E + "2" + E + "x" + "4AH" + E + "x" + "4zz" + E + "x0",
        ["Room 101  Ahmed (Single, 2 night(s))", "No guest found with that name"], []),
    "search empty text rejected": ("4" + E + "x0", ["Search text cannot be empty"], []),
    "cancel reservation (Y)": (
        "11ali" + E + "2" + E + "x" + "2101" + E + "y" + "0",
        ["Cancel reservation of Ali? (Y/N)", "Reservation cancelled", "Occupied rooms  :  0 of 10"], []),
    "cancel with N keeps the room": (
        "11ali" + E + "2" + E + "x" + "2101" + E + "n" + "0", ["Action cancelled", "Occupied rooms  :  1 of 10"], []),
    "cancel vacant / invalid room": (
        "2101" + E + "x" + "250" + E + "x0", ["not currently occupied", "Invalid room number"], []),
    "check-out adds to revenue": (
        "11ali" + E + "3" + E + "x" + "5101" + E + "x" + "6x0",
        ["FINAL BILL", "Check-out complete", "Check-outs done :  1", "Revenue (Rs)    :  Rs 6300"], []),
    "32-bit revenue > 65535 (ADD/ADC + PutDword)": (
        "13sara" + E + "8" + E + "x" + "12bilal" + E + "10" + E + "x" + "5109" + E + "x" + "5105" + E + "x" + "6x0",
        ["Rs 78435", "Check-outs done :  2"], []),
    "occupancy report": (
        "11a" + E + "1" + E + "x" + "11b" + E + "1" + E + "x" + "12c" + E + "1" + E + "x" + "6x0",
        ["HOTEL REPORT", "Occupied rooms  :  3 of 10", "Vacant rooms    :  7", "30 %"], []),
    "menu selection via ENTER (item 3 = view rooms)": (
        "{DOWN}{DOWN}" + E + "x0", ["ALL ROOMS"], []),
    "exit via menu item (UP wraps to Exit)": (
        "{UP}" + E, [], []),
    "ESC exits": ("{ESC}", [], []),
}

if __name__ == "__main__":
    failed = 0
    for name, (keys, expected, absent) in SCENARIOS.items():
        r = run(EXE, keys)
        alltext = "\n".join(s["text"] for s in r["screens"])
        missing = [e for e in expected if e not in alltext]
        bad = [a for a in absent if a in r["final"]["text"]]
        ok = not missing and not bad and r["exit"] == 0 and r["error"] is None
        print(("PASS  " if ok else "FAIL  ") + name)
        if not ok:
            failed += 1
            print("      missing:", missing, "present:", bad, "exit:", r["exit"], "error:", r["error"])
    print(f"\n{len(SCENARIOS) - failed}/{len(SCENARIOS)} scenarios passed")
    sys.exit(1 if failed else 0)
