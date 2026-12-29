# Una ronda entera: esculpe con tu parte y saca la hoja comparada. Se para si falla el esculpido.
#   herramientas\blender\comun\ronda.ps1 <parte.py> <tema> -Salida r3 [-Vistas a,b] [-Borrador] [-Libre]
# La hoja usa el último .blend que haya guardado el parte (T.guardar_parte). -Borrador: TALLER_CALIDAD=2.
# -Libre: añade a la hoja cuatro ángulos sin lámina (hoja.py --libre).
param(
    [Parameter(Mandatory, Position = 0)][string]$Parte,
    [Parameter(Mandatory, Position = 1)][string]$Tema,
    [Parameter(Mandatory)][string]$Salida,
    [string[]]$Vistas = @(),
    [switch]$Borrador,
    [switch]$Libre
)
$ErrorActionPreference = "Stop"
$lanzar = Join-Path $PSScriptRoot "lanzar.ps1"
$reloj = [System.Diagnostics.Stopwatch]::StartNew()
$antes = $env:TALLER_CALIDAD
try {
    if ($Borrador) { $env:TALLER_CALIDAD = "2" }
    $salio = @(& $lanzar $Parte -Ultimas 100000)
    $codigo = $LASTEXITCODE
    $salio | Select-Object -Last 60
    if ($codigo) { "ERROR: falla el parte; no se saca la hoja."; exit $codigo }
    $guardado = $salio | Where-Object { $_ -match "^PARTE -> (.+) \(\d+ objetos\)\s*$" } | Select-Object -Last 1
    if (-not $guardado) { "ERROR: el parte no ha guardado nada (falta T.guardar_parte); no se saca la hoja."; exit 1 }
    $null = $guardado -match "^PARTE -> (.+) \(\d+ objetos\)\s*$"
    $argumentos = "$Tema `"$($Matches[1])`" --salida $Salida"
    if ($Vistas.Count) { $argumentos += " --vistas $($Vistas -join ',')" }
    if ($Libre) { $argumentos += " --libre" }
    & $lanzar (Join-Path $PSScriptRoot "hoja.py") -Argumentos $argumentos
    $codigo = $LASTEXITCODE
    "RONDA $Salida en $([int]$reloj.Elapsed.TotalSeconds) s"
    exit $codigo
}
finally { $env:TALLER_CALIDAD = $antes }
