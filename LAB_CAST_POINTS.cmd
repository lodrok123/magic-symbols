@echo off
rem 7/12: el lab de VFX con el modo CAST POINTS puesto (Ctrl+P dentro del lab hace lo mismo).
rem Espacio = apuntar (carga en bucle) / Espacio otra vez = disparar; Retroceso cancela; 1-7 familia; K pausa, J paso, L camara lenta, F foco en el cast point; raton dcho. gira, rueda acerca.
cd /d "%~dp0"
set /p GODOT_REVISION=<tools\godot_local.txt
"%GODOT_REVISION%" --path "%~dp0." res://laboratorios/LabVfxComparativa3D.tscn -- cast-points
