@echo off
rem 23/12/2026 - Las siete salas de cuestas de los bosques, en sus niveles de la ruta. Al cerrar cada ventana se abre la siguiente. Alt+numero lleva a la sala.
rem Con 1, 2 o 3 detras se abre solo ese bosque: probar_cuestas_bosques.cmd 3
rem Prueba: herramientas/prueba_cuestas_bosques.gd y herramientas/prueba_cuestas_ruta.gd
setlocal
set "RAIZ=%~dp0.."
set "GODOT=%GODOT_EXE%"
if "%GODOT%"=="" set /p GODOT=<"%~dp0godot_local.txt"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
if not exist "%GODOT%" (echo No se encuentra Godot. Revisa tools\godot_local.txt & pause & exit /b 1)
if "%~1"=="2" goto dos
if "%~1"=="3" goto tres
echo Bosque 01. Alt+1: El vallecito.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuestasBosque01.tscn
if "%~1"=="1" exit /b
:dos
echo Bosque 02. Alt+4: La cornisa. Alt+5: Desde arriba. Alt+6: El contrapeso.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaPuzlesFisica.tscn
if "%~1"=="2" exit /b
:tres
echo Bosque 03. Alt+1: El calzo. Alt+2: Lo que pesa no sube. Alt+3: La hondonada.
"%GODOT%" --path "%RAIZ%" res://escenas/PruebaCuestasBosque03.tscn
