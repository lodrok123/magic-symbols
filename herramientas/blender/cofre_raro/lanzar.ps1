# Rehace el cofre raro: modelo + textura + animaciones (arte/meshy/piezas/cofre_raro.glb) y las hojas de comparación (output/cofre_raro).
#   .\herramientas\blender\cofre_raro\lanzar.ps1                 todo
#   .\herramientas\blender\cofre_raro\lanzar.ps1 -Solo fotos     solo las hojas, con el GLB que haya
#   -Muestras / -MuestrasHorno bajas para iterar.
param([string]$Solo = '', [int]$Muestras = 32, [int]$MuestrasHorno = 24, [string]$Hojas = 'vistas,apertura,detalles')
$b = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$raiz = (Resolve-Path "$PSScriptRoot\..\..\..").Path
$glb = "$raiz\arte\meshy\piezas\cofre_raro.glb"
$out = "$raiz\output\cofre_raro"
New-Item -ItemType Directory -Force $out | Out-Null
$t = Get-Date
if ($Solo -ne 'fotos') {
  & $b --background --factory-startup --python "$PSScriptRoot\modelo.py" -- $glb $MuestrasHorno 2048 | Select-String 'PIEZA|Error|Traceback|line \d'
}
if ($Solo -ne 'modelo') {
  & $b --background --factory-startup --python "$PSScriptRoot\hoja.py" -- $glb $out $Muestras "$Hojas" | Select-String 'AJUSTE|HOJAS|Error|Traceback|line \d'
}
"{0:N0} s" -f ((Get-Date) - $t).TotalSeconds
