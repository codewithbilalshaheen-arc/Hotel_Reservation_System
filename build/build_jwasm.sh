#!/bin/sh
# Linux / macOS / WSL: assemble straight to a DOS .EXE with JWasm (no linker needed)
cd "$(dirname "$0")/.." || exit 1
jwasm -mz -Fo bin/HOTEL.EXE src/hotel.asm && echo "Built bin/HOTEL.EXE"
