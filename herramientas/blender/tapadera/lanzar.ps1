# Rehace la tapadera del goblin: modelo + atlas pintado (arte/meshy/piezas/goblin_tapadera.glb) y la hoja
# comparada con la lámina (docs/conceptos/tapadera/comparada.jpg).
#   .\herramientas\blender\tapadera\lanzar.ps1 -Publicar           todo, calidad final, y lo copia a arte/
#   .\herramientas\blender\tapadera\lanzar.ps1 -Rapido             1024 y pocas muestras, para iterar
#   .\herramientas\blender\tapadera\lanzar.ps1 -Solo fotos         solo la hoja, con el GLB que haya
param([string]$Solo = '', [switch]$Rapido, [switch]$Publicar, [string]$Ronda = '')
$b = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
$raiz = (Resolve-Path "$PSScriptRoot\..\..\..").Path
# Se hornea siempre a output/tapadera/prueba.glb; solo con -Publicar pasa a arte/ (para no cambiarle la pieza al juego a media prueba).
$glb = "$raiz\output\tapadera\prueba.glb"
$out = "$raiz\output\tapadera"
$hoja = if ($Ronda) { "$out\ronda_$Ronda.png" } else { "$out\comparada.png" }
$res = if ($Rapido) { 1024 } else { 2048 }
$mh = if ($Rapido) { 8 } else { 48 }
$mf = if ($Rapido) { 8 } else { 48 }
New-Item -ItemType Directory -Force $out | Out-Null
$t = Get-Date
if ($Solo -ne 'fotos') {
  & $b --background --factory-startup --python "$PSScriptRoot\modelo.py" -- $glb $mh $res | Select-String 'PIEZA|Error|Traceback|line \d'
}
if ($Publicar) {
  $pieza = "$raiz\arte\meshy\piezas\goblin_tapadera"
  Copy-Item $glb "$pieza.glb" -Force
  python "$PSScriptRoot\atlas.py" "$pieza.glb" "${pieza}_tapadera_atlas.jpg"      # Godot no lo reescribe solo
}
if ($Solo -ne 'modelo') {
  & $b --background --factory-startup --python "$PSScriptRoot\hoja.py" -- $glb $out $hoja $mf | Select-String 'HOJAS|Error|Traceback|line \d'
  if (-not $Ronda) { python "$PSScriptRoot\a_jpg.py" $hoja "$raiz\docs\conceptos\tapadera\comparada.jpg" }
}
"{0:N0} s" -f ((Get-Date) - $t).TotalSeconds
