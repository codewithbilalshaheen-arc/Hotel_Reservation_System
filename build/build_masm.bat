@echo off
REM Windows / DOSBox with MASM 6.x (ML.EXE + LINK.EXE on the PATH)
cd /d "%~dp0.."
ml /c /Fobin\hotel.obj src\hotel.asm
if errorlevel 1 goto end
link bin\hotel.obj,bin\HOTEL.EXE,nul,,,
echo Built bin\HOTEL.EXE
:end
