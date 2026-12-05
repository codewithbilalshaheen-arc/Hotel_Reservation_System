@echo off
REM DOSBox with Borland TASM + TLINK
cd /d "%~dp0.."
tasm src\hotel_ui.asm bin\hotel_ui.obj
if errorlevel 1 goto end
tlink bin\hotel_ui.obj,bin\HOTEL_UI.EXE
echo Built bin\HOTEL_UI.EXE
:end
