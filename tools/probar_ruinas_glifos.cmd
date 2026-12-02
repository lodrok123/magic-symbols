@echo off
setlocal
cd /d "%~dp0.."
set /p GODOT_RUINAS=<tools\godot_local.txt
"%GODOT_RUINAS%" --path "%CD%" res://escenas/PruebaRuinasGlifos.tscn
endlocal
