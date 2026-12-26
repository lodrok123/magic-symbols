@echo off
rem 24/12/2026 - El Bosque 03 unido: llegada, las tres salas de cuestas con las hojas I a III, la caseta de Leonardo y la bajada por el hogar.
rem Mapa: mundo\datos_nivel\mapas\PuestoLeonardo.txt. Pruebas: herramientas\prueba_puesto_leonardo.gd, prueba_cuestas_ruta.gd y prueba_cuestas_bosques.gd
setlocal
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
"%GODOT%" --path "%~dp0.." res://escenas/PuestoLeonardo.tscn
