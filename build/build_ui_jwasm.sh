#!/bin/sh
# Linux / macOS / WSL: assemble the text-mode UI version with JWasm
cd "$(dirname "$0")/.." || exit 1
jwasm -mz -Fo bin/HOTEL_UI.EXE src/hotel_ui.asm && echo "Built bin/HOTEL_UI.EXE"
