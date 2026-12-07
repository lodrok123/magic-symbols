param([int]$Numero = 0)
$ErrorActionPreference = 'Stop'
$raizConceptos = Split-Path $PSScriptRoot -Parent
$manifestConceptos = Get-Content -LiteralPath (Join-Path $raizConceptos 'laboratorios/puzles_concepto/conceptos.json') -Raw -Encoding UTF8 | ConvertFrom-Json
if ($Numero -eq 0) {
    Write-Host 'MAPAS DE CONCEPTO - KIT DEMO'
    foreach ($concepto in $manifestConceptos.conceptos) { Write-Host ('{0,2}  {1}' -f $concepto.n, $concepto.titulo) }
    $Numero = [int](Read-Host 'Numero del mapa (1-20)')
}
if ($Numero -lt 1 -or $Numero -gt 20) { throw 'El numero debe estar entre 1 y 20.' }
$rutaGodotConceptos = $env:GODOT_EXE
if (-not $rutaGodotConceptos) { $rutaGodotConceptos = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'godot_local.txt') -Raw).Trim().Trim('"') }
if (-not (Test-Path -LiteralPath $rutaGodotConceptos)) { $rutaGodotConceptos = Join-Path $PSScriptRoot 'Godot_v4.7.2-stable_win64.exe' }
if (-not (Test-Path -LiteralPath $rutaGodotConceptos)) { throw 'No se encuentra Godot. Revisa tools/godot_local.txt.' }
$escenaConceptos = 'res://escenas/PruebaPtConcepto{0:D2}.tscn' -f $Numero
& $rutaGodotConceptos --path $raizConceptos $escenaConceptos
