@echo off
"%~dp0tools\Godot_v4.7.2-stable_win64.exe" --path "%~dp0." --script res://herramientas/demo_interfaz.gd %*
if errorlevel 1 pause
