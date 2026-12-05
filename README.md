# Hotel Reservation System (8086 Assembly)

CS-226/L Computer Organization and Assembly Language - Semester Project (CLO-3)
Air University Islamabad, Department of Creative Technologies

A hotel reservation system for 16-bit DOS, written entirely in Intel 8086 assembly.
It comes in TWO versions that share the same rules:

* **`HOTEL_UI.EXE` - text-mode user interface (recommended for the demo).** Colour windows, a menu you
  steer with the UP/DOWN arrows, a live colour room map (green = vacant, red = occupied), pop-up forms,
  bills and a status panel - all written straight into video memory in assembly.
* **`HOTEL.EXE` - plain console version** (the original, kept as a fallback).

## Folder structure

```
HotelReservation/
├── README.md                  <- this file
├── src/
│   ├── hotel_ui.asm           <- text-mode UI version (~2100 lines, commented)
│   └── hotel.asm              <- original console version (~1100 lines)
├── bin/
│   ├── HOTEL_UI.EXE           <- ready-to-run UI version
│   └── HOTEL.EXE              <- ready-to-run console version
├── build/
│   ├── build_jwasm.sh         <- Linux/macOS/WSL build (JWasm)
│   ├── build_masm.bat         <- Windows/DOSBox build (MASM 6.x: ML + LINK)
│   └── build_tasm.bat         <- DOSBox build (Borland TASM + TLINK)
├── docs/
│   ├── Project_Report.docx    <- 3-page report (Times New Roman 12, 1.15, justified)
│   ├── Presentation.pptx      <- 7-slide talk (10-15 min with live demo)
│   ├── flowchart.png / .dot   <- program flowchart (Graphviz source included)
│   └── Viva_Questions.md      <- likely examiner questions with answers
├── screenshots/               <- sample outputs (rendered from real program output)
├── gui/                       <- OPTIONAL Python/Tkinter window (extra, not assembly)
├── tests/
│   ├── run_emulator.py / test_hotel.py        <- console version: 15 scenarios
│   ├── run_emulator_ui.py / test_hotel_ui.py  <- UI version: 25 scenarios (reads video memory)
│   └── requirements.txt
└── tools/                     <- screenshot generators (console + UI)
```

## Features

| Menu | Action |
|------|--------|
| 1 | Book a room (type, guest name, nights) and print a bill |
| 2 | Cancel a reservation |
| 3 | View all 10 rooms in a table |
| 4 | Search guest by name (case-insensitive, "starts with") |
| 5 | Check-out: final bill, adds to revenue, frees the room |
| 6 | Occupancy % and total revenue report |

Rooms 101-104 Single (Rs 2000), 105-108 Double (Rs 3500), 109-110 Suite (Rs 6000) per night.
Stay of 7+ nights: 10% discount. Tax: 5% on the discounted amount. Max stay: 10 nights.

## Keys in the UI version

UP / DOWN + ENTER choose a menu item, or press 1-6 directly. 0 or ESC exits.
Inside a form: type, BACKSPACE edits, ENTER accepts, ESC cancels.

## How to run in VS Code

1. File > Open Folder > `HotelReservation`. Install DOSBox (https://www.dosbox.com) so `dosbox` is on your PATH.
2. Press **Ctrl+Shift+B** (runs "Run UI version (DOSBox)") or Terminal > Run Task for the other tasks.
3. Rebuild after editing: task "Build UI (JWasm ...)" or "Build UI (MASM, Windows)".

## How to run

**Option A - DOSBox (recommended, works on Windows/macOS/Linux)**
1. Install DOSBox (https://www.dosbox.com).
2. Start DOSBox and type:
   ```
   mount E:\HotelReservation
   E:
   cd bin
   HOTEL.EXE
   ```
   (Windows example: `mount c C:\Users\you\HotelReservation`)
   Use `HOTEL_UI.EXE` for the colour interface (or `HOTEL.EXE` for the console version).

**Option B - Rebuild from source**
- UI version: `sh build/build_ui_jwasm.sh` | `build\build_ui_masm.bat` | `build\build_ui_tasm.bat`
- Console version, JWasm (Linux/macOS/WSL): `sh build/build_jwasm.sh`
- MASM 6.x in DOSBox/Windows: `build\build_masm.bat`
- TASM in DOSBox: `build\build_tasm.bat`

**Option C - emu8086 (console version only)**: open `src/hotel.asm` in emu8086 and press Emulate/Run.
Note: the program was developed and tested with JWasm; emu8086 uses a slightly
different assembler, so a very small syntax tweak may be needed there.

Requirements: any 8086-compatible DOS environment (real DOS, DOSBox, Windows 32-bit
command prompt). No 386+ instructions are used.

## Run the automated tests (optional)

```
pip install -r tests/requirements.txt
python3 tests/test_hotel.py       # console version: 15/15
python3 tests/test_hotel_ui.py    # UI version: 25/25
```

## Assembly concepts (all tagged `[CONCEPT]` or commented in the source)

Data types & memory allocation (DB/DW/DUP/EQU) - addressing modes (immediate, register,
direct, indirect, based, indexed, based-indexed, indirect CALL through a jump table) -
arithmetic & logic (ADD ADC SUB MUL DIV INC DEC AND OR XOR SHL CMP) - control flow
(CMP/Jcc, JMP, LOOP) - procedures (26 PROCs) - stack (PUSH/POP, CALL/RET, digit reversal) -
string/array handling (REP MOVSB, REP STOSB, LODSB) - I/O (INT 21h, INT 10h).

## Before you submit

- Fill in your name and registration number in the report (page 1) and on slide 1.
- Run the program yourself in DOSBox and, if you like, replace the screenshots with your own.
- Read `docs/Viva_Questions.md` - you must be able to explain every procedure.
