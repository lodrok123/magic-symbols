@echo off
rem 15/12/2026: clips de marcha integrados (frenadas, medias vueltas, arranques, paso lateral al apuntar).
rem Abre la hoja de GIF (con clips / como estaba) y, al pulsar una tecla, el bosque para probarlo jugando.
rem Los GIF se regeneran con herramientas\medir_marcha_clips.gd (con ventana), herramientas\captura_revision_animacion.gd y herramientas\montar_marcha_clips.py.
cd /d "%~dp0"
if exist "output\revision_anim\marcha\MARCHA.html" (
    start "" "output\revision_anim\marcha\MARCHA.html"
) else (
    echo Faltan los GIF de esta maquina.
)
echo.
echo Mira la hoja en el navegador. Pulsa una tecla para abrir el BOSQUE y probarlo jugando.
pause >nul
call "%~dp0REVISAR_PISADAS.cmd"
