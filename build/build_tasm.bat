@echo off
REM DOSBox with Borland TASM + TLINK
cd /d "%~dp0.."
tasm src\hotel.asm bin\hotel.obj
if errorlevel 1 goto end
tlink bin\hotel.obj,bin\HOTEL.EXE
echo Built bin\HOTEL.EXE
:end
