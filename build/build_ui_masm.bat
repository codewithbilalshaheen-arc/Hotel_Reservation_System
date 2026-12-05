@echo off
REM Windows / DOSBox with MASM 6.x (ML.EXE + LINK.EXE on the PATH)
cd /d "%~dp0.."
ml /c /Fobin\hotel_ui.obj src\hotel_ui.asm
if errorlevel 1 goto end
link bin\hotel_ui.obj,bin\HOTEL_UI.EXE,nul,,,
echo Built bin\HOTEL_UI.EXE
:end
