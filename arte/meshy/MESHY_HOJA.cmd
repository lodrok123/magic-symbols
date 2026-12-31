@echo off
rem Laminas enteras a Meshy (GASTA CREDITOS solo con --gastar). Uso:  MESHY_HOJA.cmd clave ^| saldo ^| estado
rem                                                       MESHY_HOJA.cmd enviar entrada\lamina.png [--piezas a,b,c] [--gastar]
rem                                                       MESHY_HOJA.cmd recoger [hoja]
rem Necesita Python con Pillow.
cd /d "%~dp0"
python meshy_hojas.py %*
pause
