@echo off
rem 27/12/2026 - Sala del Gatipedro (tres estaciones: dormilon, hambriento y tramposo). E atrapa. Ctrl+F2: valores de cada gato. Ctrl+F4: travesuras. Y: reiniciar.
rem Prueba: godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_pt_gatipedro.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtGatipedro.tscn
