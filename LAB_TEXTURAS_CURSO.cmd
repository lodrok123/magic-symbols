@echo off
rem 10/12: el lab de VFX con la REVISION DE TEXTURAS DEL CURSO puesta (Ctrl+T dentro del lab hace lo mismo).
rem Cuatro copias del mismo efecto: 1 = como esta hoy, 2-4 = con una textura del curso.
rem Arriba/abajo fila (fuego ruido, fuego lenguas, agua causticas, agua flujo, tierra marca) · izq/dcha otras candidatas
rem 1 me quedo con la actual · 2 3 4 me quedo con esa (docs\vfx_curso\revision.json) · Tab acercar · Espacio relanzar.
rem Si salen sin textura: antes, python tools\preparar_vfx_curso.py y abrir el proyecto una vez para que importe.
cd /d "%~dp0"
set /p GODOT_REVISION=<tools\godot_local.txt
"%GODOT_REVISION%" --path "%~dp0." res://laboratorios/LabVfxComparativa3D.tscn -- texturas-curso
