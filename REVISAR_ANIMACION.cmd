@echo off
rem 15/12/2026: revision visual y funcional de A0-C. Abre la hoja de GIF y, al pulsar una tecla, la sala de magia y despues el bosque de las pisadas.
cd /d "%~dp0"
if exist "output\revision_anim\REVISION.html" (
    start "" "output\revision_anim\REVISION.html"
) else (
    echo Faltan los GIF. Se generan con herramientas\captura_revision_animacion.gd y herramientas\montar_revision_animacion.py
)
echo.
echo Mira la hoja en el navegador. Pulsa una tecla para abrir la SALA DE MAGIA (B1, B2 y C).
pause >nul
call "%~dp0REVISAR_MAGIA.cmd"
echo.
echo Pulsa una tecla para abrir el BOSQUE DE LAS PISADAS (A1 y A2).
pause >nul
call "%~dp0REVISAR_PISADAS.cmd"
