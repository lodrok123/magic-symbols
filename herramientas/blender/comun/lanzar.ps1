# Lanza Blender en segundo plano y devuelve su salida (la consola de Blender no llega por la tubería normal).
#   herramientas\blender\comun\lanzar.ps1 <guion.py> [-Blend archivo.blend] [-Argumentos "a b"] [-Filtro regex] [-Ultimas 60]
# -Argumentos: una sola cadena con varios argumentos (las rutas con espacios, entre comillas dentro:
#   -Argumentos "tema `"C:\una carpeta\x.glb`"") o una lista (-Argumentos "tema","C:\una carpeta\x.glb").
# Blender: la variable de entorno BLENDER_EXE o la versión más nueva instalada en C: o E:.
# Como mucho tres Blender a la vez entre todas las sesiones que usen este guion.
param(
    [Parameter(Mandatory, Position = 0)][string]$Guion,
    [string]$Blend = "",
    [string[]]$Argumentos = @(),
    [string]$Filtro = "",
    [int]$Ultimas = 60,
    [Parameter(ValueFromRemainingArguments)][object[]]$Resto = @()
)
$ErrorActionPreference = "Stop"

function Find-Blender {
    if ($env:BLENDER_EXE) {
        if (Test-Path -LiteralPath $env:BLENDER_EXE -PathType Leaf) { return $env:BLENDER_EXE }
        throw "BLENDER_EXE apunta a '$($env:BLENDER_EXE)', que no existe."
    }
    foreach ($raiz in "C:\Program Files\Blender Foundation", "E:\Program Files\Blender Foundation", "E:\Blender Foundation") {
        if (-not (Test-Path -LiteralPath $raiz)) { continue }
        $v = Get-ChildItem -LiteralPath $raiz -Directory -Filter "Blender *" |
            Where-Object { Test-Path -LiteralPath (Join-Path $_.FullName "blender.exe") } |
            Sort-Object { if ($_.Name -match "(\d+)\.(\d+)") { [version]"$($Matches[1]).$($Matches[2])" } else { [version]"0.0" } } -Descending |
            Select-Object -First 1
        if ($v) { return (Join-Path $v.FullName "blender.exe") }
    }
    throw "No encuentro Blender: pon la ruta de blender.exe en la variable de entorno BLENDER_EXE."
}

# Comillas según las reglas de la línea de órdenes de Windows.
function ConvertTo-Argumento([string]$a) {
    if ($a -ne "" -and $a -notmatch '[\s"]') { return $a }
    $a = $a -replace '(\\*)"', '$1$1\"'
    $a = $a -replace '(\\+)$', '$1$1'
    return "`"$a`""
}

$ruta = $null
foreach ($c in $Guion, (Join-Path $PSScriptRoot $Guion), (Join-Path (Split-Path $PSScriptRoot) $Guion)) {
    if (Test-Path -LiteralPath $c -PathType Leaf) { $ruta = (Resolve-Path -LiteralPath $c).ProviderPath; break }
}
if (-not $ruta) { Write-Output "ERROR: no existe el guion $Guion"; exit 2 }
try { $blender = Find-Blender } catch { Write-Output "ERROR: $($_.Exception.Message)"; exit 2 }

$a = "-b --factory-startup "
if ($Blend) {
    if (-not (Test-Path -LiteralPath $Blend -PathType Leaf)) { Write-Output "ERROR: no existe $Blend"; exit 2 }
    $a += (ConvertTo-Argumento (Resolve-Path -LiteralPath $Blend).ProviderPath) + " "
}
$a += "--python-exit-code 7 --python " + (ConvertTo-Argumento $ruta)
$partes = @()
if ($Argumentos.Count -eq 1) {
    # una sola cadena: si es un archivo se pone entre comillas; si no, va tal cual (varios argumentos)
    if (Test-Path -LiteralPath $Argumentos[0]) { $partes += ConvertTo-Argumento $Argumentos[0] }
    elseif ($Argumentos[0]) { $partes += $Argumentos[0] }
} else {
    $partes += @($Argumentos | ForEach-Object { ConvertTo-Argumento $_ })
}
# lo que sobra en la línea (p. ej. --vistas a,b): "a,b" sin comillas llega aquí como lista
$partes += @($Resto | ForEach-Object { ConvertTo-Argumento (@($_) -join ",") })
# Cycles lee al arrancar lo que va tras "--" y "--cycles" le parece ambiguo: se pasa con otro nombre
if ($partes.Count) { $a += " -- " + (($partes -join " ") -replace '(?<=^|\s)--cycles(?=\s|$)', '--usar-cycles') }

$log = Join-Path $env:TEMP ("taller_{0}.txt" -f [guid]::NewGuid().ToString("N"))
$turnos = 1..3 | ForEach-Object { New-Object System.Threading.Mutex($false, "Local\magic_symbols_blender_$_") }
$turno = -1
$codigo = 1
try {
    try { $turno = [System.Threading.WaitHandle]::WaitAny([System.Threading.WaitHandle[]]$turnos) }
    catch [System.Threading.AbandonedMutexException] { $turno = $_.Exception.MutexIndex }
    $p = Start-Process -FilePath $blender -ArgumentList $a -PassThru -NoNewWindow -RedirectStandardOutput $log -RedirectStandardError "$log.err"
    $null = $p.Handle   # sin esto, ExitCode puede quedar vacío
    try { $p.WaitForExit() }
    finally { if (-not $p.HasExited) { $p.Kill() } }
    $codigo = $p.ExitCode
    $t = @(Get-Content -LiteralPath $log -Encoding UTF8) + @(Get-Content -LiteralPath "$log.err" -Encoding UTF8) |
        Where-Object { $_ -notmatch "HIPEW|^Blender quit|^$" }
    if ($Filtro) { $t = $t | Where-Object { $_ -match $Filtro -or $_ -match "Error|ERROR|Traceback|line \d+" } }
    $t | Select-Object -Last $Ultimas
}
finally {
    if ($turno -ge 0) { $turnos[$turno].ReleaseMutex() }
    $turnos | ForEach-Object { $_.Dispose() }
    Remove-Item -LiteralPath $log, "$log.err" -ErrorAction SilentlyContinue
}
"SALIDA $codigo"
exit $codigo
