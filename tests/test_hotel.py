#!/usr/bin/env python3
"""
Automated tests for hotel.exe  (run:  python3 tests/test_hotel.py)

Each scenario feeds scripted keystrokes to the program running on the 8086
emulator and checks that the screen contains the expected text.
Key notes: '\\r' = Enter, 'x' = "press any key" after each menu action.
"""
import os
import sys

sys.path.insert(0, os.path.dirname(__file__))
from run_emulator import run

EXE = os.path.join(os.path.dirname(__file__), "..", "bin", "HOTEL.EXE")

SCENARIOS = {
    # name: (keys, [expected substrings])
    "book single, 3 nights (no discount)": (
        "11ali\\r3\\rx0",
        ["Guest      : Ali", "Room       : 101 (Single)", "Subtotal   : Rs 6000",
         "Discount   : Rs 0", "Tax (5%)   : Rs 300", "TOTAL DUE  : Rs 6300"]),
    "book suite, 8 nights (10% discount)": (
        "13sara khan\\r8\\rx0",
        ["Room       : 109 (Suite)", "Subtotal   : Rs 48000",
         "Discount   : Rs 4800  (10% for 7+ nights)", "Tax (5%)   : Rs 2160",
         "TOTAL DUE  : Rs 45360"]),
    "book double, 10 nights": (
        "12bilal\\r10\\rx0",
        ["Room       : 105 (Double)", "Subtotal   : Rs 35000", "TOTAL DUE  : Rs 33075"]),
    "invalid menu choice": ("9x0", ["Invalid choice"]),
    "invalid room type": ("17x0", ["Invalid room type"]),
    "invalid nights (0 and 11)": ("11ali\\r0\\rx11ali\\r11\\rx0", ["Nights must be between 1 and 10"]),
    "empty name is rejected": ("11\\rbob\\r2\\rx0", ["Name cannot be empty", "Reservation CONFIRMED"]),
    "all singles full -> 5th booking refused": (
        "11a\\r1\\rx" "11b\\r1\\rx" "11c\\r1\\rx" "11d\\r1\\rx" "11e\\r1\\rx0",
        ["Sorry, no vacant room of that type"]),
    "view rooms table": (
        "11ali\\r3\\rx3x0",
        ["101   Single  2000   OCCUPIED  3       Ali", "102   Single  2000   VACANT    -",
         "109   Suite   6000   VACANT    -"]),
    "search is case-insensitive prefix": (
        "11Ahmed\\r2\\rx" "11bilal\\r2\\rx" "4AH\\rx" "4zz\\rx0",
        ["Match found -> Room 101 (Ahmed)", "No guest found with that name"]),
    "cancel reservation": (
        "11ali\\r2\\rx" "2101\\rx" "3x0",
        ["Reservation cancelled", "101   Single  2000   VACANT"]),
    "cancel vacant / invalid room": ("2101\\rx" "250\\rx0",
                                     ["not currently occupied", "Invalid room number"]),
    "check-out adds to revenue": (
        "11ali\\r3\\rx" "5101\\rx" "6x0",
        ["Check-out complete", "Completed check-outs: 1", "Revenue collected   : Rs 6300"]),
    "32-bit revenue > 65535 (ADD/ADC + PrintDword)": (
        "13sara\\r8\\rx" "12bilal\\r10\\rx" "5109\\rx" "5105\\rx" "6x0",
        ["Revenue collected   : Rs 78435", "Completed check-outs: 2"]),
    "occupancy report": (
        "11a\\r1\\rx" "11b\\r1\\rx" "12c\\r1\\rx" "6x0",
        ["Occupied rooms      : 3 of 10", "Vacant rooms        : 7", "Occupancy rate      : 30 %"]),
}

if __name__ == "__main__":
    failed = 0
    for name, (keys, expected) in SCENARIOS.items():
        text, code = run(EXE, keys)
        missing = [e for e in expected if e not in text]
        ok = not missing and code == 0
        print(("PASS  " if ok else "FAIL  ") + name)
        if not ok:
            failed += 1
            print("      missing:", missing, " exit code:", code)
    print(f"\n{len(SCENARIOS) - failed}/{len(SCENARIOS)} scenarios passed")
    sys.exit(1 if failed else 0)
