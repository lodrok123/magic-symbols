@echo off
setlocal
set "GODOT=%GODOT_EXE%"
if not defined GODOT set /p "GODOT="<"%~dp0tools\godot_local.txt"
"%GODOT%" --path "%~dp0." res://escenas/CanouroFase1.tscn
