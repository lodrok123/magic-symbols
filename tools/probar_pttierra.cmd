@echo off
rem 19/12/2026 - Nivel de playtest PtTierra: identidad de la tierra (tanda tierra_identidad). Salas: la regla (sobre el agua la losa se desvanece), la piedra que se encaja, el muro que cae a la sima, rocas a la sima empujar goblins al vacio, la columna que cae de puente, la balanza nivelada, el ascensor de contrapeso, la losa que te lleva (tramo y otra vez la misma tecla) y la tierra que sube el agua. R: reiniciar.
rem Se regenera con: godot --headless --path . --script res://herramientas/crear_pttierra.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if not exist "%RAIZ%\escenas\PruebaPtTierra.tscn" (echo Falta el nivel: ejecuta herramientas\crear_pttierra.gd & pause & exit /b 1)
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPtTierra.tscn
