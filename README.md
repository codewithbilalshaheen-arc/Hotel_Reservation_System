# Hotel Reservation System (8086 Assembly)

CS-226/L Computer Organization and Assembly Language - Semester Project (CLO-3)
Air University Islamabad, Department of Creative Technologies

A hotel reservation system for 16-bit DOS, written entirely in Intel 8086 assembly.
It comes in TWO versions that share the same data layout, rules and file format:

* **`HOTEL_UI.EXE` - text-mode user interface (recommended for the demo).** Colour windows, a menu you
  steer with the arrow keys or the mouse, a live colour room map (green = vacant, red = occupied now,
  brown = reserved for a later date), pop-up forms, bills, a 30-day booking calendar and a status panel,
  all written straight into video memory.
* **`HOTEL.EXE` - plain console version.** Same features and same `HOTEL.DAT` file, without colours and mouse.

## What is new in this version

The limitations and future-work items of the first version are all implemented:

| Before | Now |
|--------|-----|
| Data lost when the program closed | Saved to `HOTEL.DAT` after every change and loaded at start-up (INT 21h AH = 3Ch, 3Dh, 3Fh, 40h, 3Eh); signature and checksum detect a damaged file |
| 10 rooms, names of 14 characters | 20 rooms (101-120), names up to 24 characters, 40 reservations |
| Room assigned automatically | The free rooms of the chosen type are listed; type a room number or press ENTER for the first free one |
| No dates, no overlap detection | Check-in date + nights; overlapping stays are refused, back-to-back stays are allowed, past dates are refused |
| - | 30-day booking calendar for all rooms (menu 7) |
| - | Operator password (first password: `admin`), changeable in menu 9 |
| - | Daily report written to `RPyymmdd.TXT` (menu 8) |
| - | Mouse support through INT 33h in `HOTEL_UI.EXE` |

## Folder structure

```
Hotel_Reservation_System/
├── README.md
├── src/
│   ├── hotel_ui.asm           text-mode UI version
│   └── hotel.asm              console version
├── bin/
│   ├── HOTEL_UI.EXE           ready-to-run UI version
│   └── HOTEL.EXE              ready-to-run console version
├── build/                     build scripts (JWasm, MASM, TASM) for both versions
├── docs/
│   ├── Project_Report.docx    project report (includes section 8, Limitations and Future Work)
│   ├── Presentation.pptx      8-slide talk
│   ├── flowchart.png / .dot   program flowchart (Graphviz source included)
│   ├── flowchart_slide.png    wide flowchart used on the slide
│   └── Viva_Questions.md      likely examiner questions with answers
├── screenshots/               sample outputs rendered from the real programs
├── gui/                       OPTIONAL Python/Tkinter window (extra, not assembly)
├── tests/
│   ├── run_emulator.py / test_hotel.py        console version: 61 checks
│   ├── run_emulator_ui.py / test_hotel_ui.py  UI version: 104 checks (reads video memory)
│   ├── test_core.py                           Python model: 13 unit tests
│   └── requirements.txt
└── tools/                     screenshot generators (console + UI)
```

## Menu

| Key | Action |
|-----|--------|
| 1 | Book a room: type, guest name, check-in date, nights, free-room list, room choice, bill |
| 2 | Cancel a reservation (steps through the room's reservations) |
| 3 | View all 20 rooms with today's status |
| 4 | Search guest by name (case-insensitive, "starts with") |
| 5 | Check-out: final bill, adds to revenue, frees the booking |
| 6 | Occupancy % and total revenue |
| 7 | Booking calendar (30 days, all rooms) |
| 8 | Write the daily report file `RPyymmdd.TXT` |
| 9 | Change the operator password |
| 0 | Exit |

Rooms 101-108 Single (Rs 2000), 109-116 Double (Rs 3500), 117-120 Suite (Rs 6000) per night.
Stay of 7+ nights: 10% discount. Tax: 5% on the discounted amount. Maximum stay: 10 nights.
Dates are written DD/MM/YYYY (2000-2099); pressing ENTER on the date means today.

## Keys in the UI version

UP / DOWN + ENTER choose a menu item, or press 1-9 directly; 0 or ESC exits. With a mouse, click a menu
item to open it; a click also closes message screens. Inside a form: type, BACKSPACE edits, ENTER accepts,
ESC cancels. In the calendar: LEFT / RIGHT move one week, PGUP / PGDN one month, HOME returns to today.
In the console version the calendar uses N (next week), P (previous week), H (today), Q (quit).

## Data files

* `HOTEL.DAT` - all reservations, revenue and the password, created in the folder you run the program from.
  Delete it to start with an empty hotel. The password is stored as plain text; the checksum only detects
  accidental damage.
* `RPyymmdd.TXT` - daily report (for example `RP261210.TXT` for 10 December 2026).

## How to run

**Option A - DOSBox (recommended, works on Windows/macOS/Linux)**
1. Install DOSBox (https://www.dosbox.com).
2. Start DOSBox and type (adjust the path):
   ```
   mount c C:\path\to\Hotel_Reservation_System
   c:
   cd bin
   HOTEL_UI.EXE
   ```
   Use `HOTEL.EXE` for the console version. The first password is `admin`.

**Option B - Rebuild from source**
- UI version: `sh build/build_ui_jwasm.sh` | `build\build_ui_masm.bat` | `build\build_ui_tasm.bat`
- Console version: `sh build/build_jwasm.sh` | `build\build_masm.bat` | `build\build_tasm.bat`

The sources were assembled and tested with JWasm in strict 8086 mode (`jwasm -0 -mz`). The MASM and TASM
scripts are provided as in the first version but were not run for this update.

**Option C - emu8086**: the programs use DOS file and mouse interrupts and a 8 KB report buffer, so use
DOSBox or a real DOS environment instead.

Requirements: any 8086-compatible DOS environment (real DOS, DOSBox, Windows 32-bit command prompt).
No 386+ instructions are used. The mouse is optional.

## Run the automated tests (optional)

```
pip install -r tests/requirements.txt
python3 tests/test_hotel.py       # console version: 61 checks
python3 tests/test_hotel_ui.py    # UI version: 104 checks
python3 tests/test_core.py        # Python model: 13 tests
```

The emulator scripts run the real `.EXE` files on a 16-bit x86 emulator (Unicorn) with a virtual DOS
(keyboard, mouse, date, files), so the tests also cover file saving and loading.

## Optional Python window

`python3 gui/hotel_gui.py` opens a Tkinter version of the same rules (login, dates, room choice, calendar,
daily report). It stores its data in `hotel_data.json`. It needs Tkinter and was checked here only with a
stand-in toolkit, not on a real display.

## Assembly concepts used

Data types and memory allocation (DB/DW/DUP/EQU, one contiguous persistent block) - addressing modes
(immediate, register, direct, indirect, based, indexed, based-indexed, indirect CALL through a jump table) -
arithmetic and logic (ADD ADC SUB MUL DIV INC DEC AND OR XOR SHL SHR CMP) - control flow (CMP/Jcc, JMP, LOOP,
JCXZ) - procedures (66 in the console version, 94 in the UI version) - stack (PUSH/POP, CALL/RET, digit
reversal) - string/array handling (REP MOVSB, STOSB, STOSW, CMPSB, LODSB) - I/O (INT 21h console, date and
files, INT 10h, INT 16h, INT 33h mouse, direct video memory).

## Before you submit

- Fill in your name and registration number in the report (page 1) and on slide 1.
- Run the program yourself in DOSBox and, if you like, replace the screenshots with your own.
- Read `docs/Viva_Questions.md` - you must be able to explain every procedure.
