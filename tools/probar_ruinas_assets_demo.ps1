param([ValidateSet('compactas','especiales','')][string]$Grupo = '')
$ErrorActionPreference = 'Stop'
$raizRuinas = Split-Path $PSScriptRoot -Parent
if (-not $Grupo) {
    Write-Host 'RUINAS - KIT DEMO - PROPUESTA PENDIENTE DE PLAYTEST'
    Write-Host '1. Seis salas compactas (3 x 3)'
    Write-Host '2. Cuatro instalaciones opcionales'
    $opcionRuinas = Read-Host 'Recorrido (1 o 2)'
    if ($opcionRuinas -eq '1') { $Grupo = 'compactas' }
    elseif ($opcionRuinas -eq '2') { $Grupo = 'especiales' }
    else { throw 'Elige 1 o 2.' }
}
$godotRuinas = $env:GODOT_EXE
if (-not $godotRuinas) { $godotRuinas = (Get-Content -LiteralPath (Join-Path $PSScriptRoot 'godot_local.txt') -Raw).Trim().Trim('"') }
if (-not (Test-Path -LiteralPath $godotRuinas)) { $godotRuinas = Join-Path $PSScriptRoot 'Godot_v4.7.2-stable_win64.exe' }
if (-not (Test-Path -LiteralPath $godotRuinas)) { throw 'No se encuentra Godot. Revisa tools/godot_local.txt.' }
$nombreRuinas = if ($Grupo -eq 'compactas') { 'PtRuinasAssetsCompactas' } else { 'PtRuinasAssetsEspeciales' }
if (-not (Test-Path -LiteralPath (Join-Path $raizRuinas ('escenas/Prueba' + $nombreRuinas + '.tscn')))) {
    throw 'Faltan los mapas: ejecuta herramientas/generar_ruinas_assets_demo.gd con -- --exportar.'
}
Write-Host 'Alt + numero: entrada de cada sala. R: reiniciar.'
& $godotRuinas --path $raizRuinas ('res://escenas/Prueba' + $nombreRuinas + '.tscn')
