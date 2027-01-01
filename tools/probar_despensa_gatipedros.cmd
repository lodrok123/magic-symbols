@echo off
rem 31/12/2026 - La despensa de los Gatipedros: cuatro capturas (dormilon, pasillo de dos bocas, el de la otra orilla y el aguador). Fuera de la ruta.
rem Teclas: WASD andar (Mayus corre), 1/2/3 lanzar la pagina, T o H libro, E atrapa. Ctrl+F2: valores de cada gato. Ctrl+F4: travesuras. Y: reiniciar.
rem Prueba: godot --headless --fixed-fps 60 --path . --script res://herramientas/prueba_pt_despensa_gatipedros.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtDespensaGatipedros.tscn
