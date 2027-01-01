@echo off
rem medir_demo.cmd - prueba de rendimiento de toda la ruta de la demo (22/12/2026): coste de cada parte, tirones, scripts y memoria entre niveles.
rem Compara con docs\rendimiento\base_demo.json y dice que ha empeorado. Cierra antes todos los Godot (si hay alguno abierto, avisa y no mide)
rem y no toques el raton ni el teclado mientras mide (se abren ventanas durante una hora larga).
rem   tools\medir_demo.cmd                                  la ruta entera
rem   tools\medir_demo.cmd --niveles BosqueProto02          un nivel
rem   tools\medir_demo.cmd --solo coste                     solo una de las cuatro medidas (coste, tirones, cpu, fugas)
rem   tools\medir_demo.cmd --fijar-base                     guarda lo medido como la nueva referencia
cd /d "%~dp0.."
python herramientas\medir_demo.py %*
if "%~1"=="" pause
