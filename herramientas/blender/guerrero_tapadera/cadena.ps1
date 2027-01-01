# Rehace todo desde output/guerrero_tapadera/partes: malla de juego, texturas, esqueleto, GLB y láminas.
#   powershell -NoProfile -ExecutionPolicy Bypass -File herramientas\blender\guerrero_tapadera\cadena.ps1
#   -Borrador  atlas 1024 y pocas muestras, salida en juego\_borrador
#   -Desde <paso>  sigue a medias (copiar, baja:torso, recorte, uv, cocer:torso, ao, componer, hoja_alta, hoja_baja, rig, poses)
#   -Hasta <paso>  se para después de ese paso
param([switch]$Borrador, [string]$Desde = "", [string]$Hasta = "")
$ErrorActionPreference = "Stop"
$aqui = $PSScriptRoot
$lanzar = Join-Path (Split-Path $aqui) "comun\lanzar.ps1"
$pasos = @("copiar", "baja:cabeza", "baja:torso", "baja:brazos", "baja:piernas", "baja:espada", "recorte", "uv",
    "cocer:cabeza", "cocer:torso", "cocer:brazos", "cocer:piernas", "cocer:espada", "ao", "componer", "hoja_alta", "hoja_baja",
    "rig", "poses")
$activo = ($Desde -eq "")
foreach ($p in $pasos) {
    if ($p -eq $Desde) { $activo = $true }
    if ($activo) {
        $guion = Join-Path $aqui "hornear.py"
        $arg = $p
        if ($p -eq "rig") { $guion = Join-Path $aqui "rig.py" }
        if ($p -eq "poses") { $guion = Join-Path $aqui "rig.py" }
        if ($Borrador) { $arg = "$p borrador" }
        $t = [Diagnostics.Stopwatch]::StartNew()
        "===== $p"
        & $lanzar $guion -Argumentos $arg -Filtro "^(AVISO|BAJA|RECORTE|ATLAS|COCIDO|RAYOS|AO|PIEZA|CUERPO|GLB|CUELLO|NUCA|ASTILLAS|ZONA|MOTAS|MEDIDA|HOJAS|PASO|CYCLES|COPIA|HUESO|ART|CLIP|MALLA|PIES|POSE|REIMPORT|MANO|DEDOS|CADERA|ESTIRA)" -Ultimas 120
        if ($LASTEXITCODE -ne 0) { "FALLO en el paso $p (código $LASTEXITCODE)"; exit 1 }
        "tiempo $p : {0:n0} s" -f $t.Elapsed.TotalSeconds
    }
    if ($p -eq $Hasta) { break }
}
