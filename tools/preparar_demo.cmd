@echo off
rem 18/12/2026 (MS-76) · Prepara la build jugable de la demo. Proceso entero: docs\PROCESO_DEMO.md
rem   preparar_demo.cmd              comprueba, exporta, prueba de humo de cada nivel de la ruta e informe
rem   preparar_demo.cmd --comprobar  solo dice si se puede exportar (no exporta)
rem   preparar_demo.cmd --zip        ademas deja el .zip para entregar
rem Sale en E:\magic-symbols-builds\MagicSymbols_demo_<fecha>_<commit>\ (informe.txt dentro).
rem 22/12/2026: desde la carpeta de este repo (antes fija en E:\magic-symbols, de otra sesion)
cd /d "%~dp0.."
python -X utf8 herramientas\preparar_demo.py %*
echo.
pause
