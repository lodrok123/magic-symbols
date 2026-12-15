@echo off
rem 15/12/2026: clips candidatos de frenada, giro, arranque y paso lateral (Mixamo) sobre la jugadora. Abre la hoja de GIF.
rem Se regenera con herramientas\captura_clips_candidatos.gd y herramientas\montar_clips_candidatos.py.
cd /d "%~dp0"
if exist "output\revision_anim\clips\CLIPS.html" (
    start "" "output\revision_anim\clips\CLIPS.html"
) else (
    echo Faltan los GIF. Los clips estan fuera de git: hay que bajarlos y capturarlos otra vez en esta maquina.
    pause
)
