@echo off
cd /d "%~dp0.."
ml /c /Fobin\hotel.obj src\hotel.asm
if errorlevel 1 goto end
link bin\hotel.obj,bin\HOTEL.EXE,nul,,,
echo Built bin\HOTEL.EXE
:end
