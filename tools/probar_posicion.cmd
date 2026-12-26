@echo off
rem Sala de prueba del glifo Posicion. F1-F4 cambia de variante, Tab ensena la tabla comparativa.
rem Prueba sin ventana: herramientas/prueba_posicion_controlada.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt ^& pause ^& exit /b 1)
"%GODOT%" --path "%RAIZ%" res://laboratorios/LabPosicionControlada.tscn %*
