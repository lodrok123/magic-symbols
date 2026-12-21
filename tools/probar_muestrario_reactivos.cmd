@echo off
rem probar_muestrario_reactivos.cmd - abre el MUESTRARIO DE REACTIVOS (12/12/2026): un sello de 7 x 7 casillas por pieza reactiva, con el kit de pruebas.
rem Es el nivel que mide herramientas\escenario_matriz_reactivos.gd; la tabla de lo medido esta en docs\MATRIZ_REACTIVOS.md.
rem   probar_muestrario_reactivos.cmd          abre el nivel para REVISAR JUGANDO: AvPag/RePag pieza, Inicio siguiente sin veredicto, F5 reinicia, Intro veredicto
rem   probar_muestrario_reactivos.cmd tabla    abre la tabla de resultados
setlocal EnableExtensions DisableDelayedExpansion
if /i "%~1"=="tabla" (
  start "" "%~dp0..\docs\MATRIZ_REACTIVOS.md"
  exit /b 0
)
set "ESCENA=res://escenas/PruebaMuestrarioReactivos.tscn"
set "TANDA="
rem   probar_muestrario_reactivos.cmd revisar  abre la tanda «reactivos» en el laboratorio de conceptos (Aceptado / A cambiar / Rechazado; J = antes/despues)
if /i "%~1"=="revisar" set "ESCENA=res://laboratorios/LabRevisionConceptos.tscn"
if /i "%~1"=="revisar" set "TANDA=-- res://docs/conceptos/reactivos"
rem   probar_muestrario_reactivos.cmd quimica  solo las siete piezas de la quimica del entorno (21/12/2026)
if /i "%~1"=="quimica" set "TANDA=-- solo=q_"
rem   probar_muestrario_reactivos.cmd formas   las variantes por FORMA del hechizo: toque, flecha y haz sostenido (21/12/2026)
if /i "%~1"=="formas" set "TANDA=-- formas"
set "GODOT=%GODOT_EXE%"
if not exist "%GODOT%" set "GODOT="
if not defined GODOT if exist "%~dp0godot_local.txt" set /p "GODOT="<"%~dp0godot_local.txt"
set "GODOT=%GODOT:"=%"
if not exist "%GODOT%" set "GODOT=%~dp0Godot_v4.7.2-stable_win64.exe"
start "" "%GODOT%" --path "%~dp0.." %ESCENA% %TANDA%
