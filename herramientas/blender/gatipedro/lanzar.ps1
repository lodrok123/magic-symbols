# Gatipedro: rehace modelo, clips, GLB, comprobacion, hojas y copia final, todo desde arte/modelos/lince.glb.
#   powershell -NoProfile -ExecutionPolicy Bypass -File C:\Users\pablo\Documents\magic-symbols\herramientas\blender\gatipedro\lanzar.ps1
#   (-SinHojas salta los renders; -Blender "ruta\blender.exe" si esta en otro sitio)
param(
    [switch]$SinHojas,
    [string]$Blender = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
)
$aqui = $PSScriptRoot
$raiz = Split-Path -Parent (Split-Path -Parent (Split-Path -Parent $aqui))
$script:codigo = 0

function Invoke-Paso([string]$guion) {
    Write-Host "== $guion"
    & $Blender --background --factory-startup --python-exit-code 1 --python (Join-Path $aqui $guion) |
        Select-String -Pattern '^(BIGOTES|OJO|BOCA|CUERNO|CUELLO|PATAS|PESOS|MODELO|CLIP|GLB|COMPRUEBA|HOJA)|Error|Traceback|line \d' |
        ForEach-Object { Write-Host $_.Line }
    $script:codigo = $LASTEXITCODE
}

foreach ($g in 'modelo.py', 'clips.py', 'exportar.py') {
    Invoke-Paso $g
    if ($script:codigo -ne 0) { Write-Host "FALLO $g"; exit 1 }
}
Invoke-Paso 'comprobar.py'
$bien = $script:codigo -eq 0
if (-not $SinHojas) { Invoke-Paso 'hojas.py' }
if (-not $bien) { Write-Host 'comprobar.py da FALLOS: no se copia el GLB a arte/modelos.'; exit 1 }
$trabajo = Join-Path $raiz 'output\gatipedro\trabajo'
Copy-Item (Join-Path $trabajo 'gatipedro.glb') (Join-Path $raiz 'arte\modelos\gatipedro.glb') -Force
Copy-Item (Join-Path $trabajo 'clips_meta.json') (Join-Path $raiz 'arte\modelos\gatipedro_clips.json') -Force
Copy-Item (Join-Path $trabajo 'clips_meta.json') (Join-Path $raiz 'docs\conceptos\gatipedro\clips_meta.json') -Force
Write-Host 'Copiado: arte/modelos/gatipedro.glb, arte/modelos/gatipedro_clips.json y docs/conceptos/gatipedro/clips_meta.json'
