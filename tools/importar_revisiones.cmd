@echo off
rem Pasa a la hoja maestra las revisiones de puzles que Pablo hace en el juego con Intro (8/12/2026).
rem Cierra antes docs\BD_INTERACTUABLES.xlsx en Excel. Luego sincroniza las plantillas del catalogo.
setlocal EnableExtensions DisableDelayedExpansion
cd /d E:\magic-symbols
python tools\validacion_puzles.py importar
pause
