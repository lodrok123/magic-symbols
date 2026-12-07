@echo off
cd /d "%~dp0"
set /p GODOT_REVISION=<tools\godot_local.txt
"%GODOT_REVISION%" --path "%~dp0." res://laboratorios/revision_animaciones/RevisionAnimaciones.tscn
