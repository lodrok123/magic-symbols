# Pasa varias pruebas de Godot A LA VEZ y resume OK / FALLO / errores (26/12/2026).
#   powershell -NoProfile -File tools\pruebas_paralelo.ps1 [-Lista tools\pruebas_rapidas.txt] [-Pruebas a,b,"prueba_cuestas -- terreno"] [-Hilos 5] [-Segundos 300] [-Salida output\pruebas_paralelo] [-Comparar carpeta]
# Cada prueba va con las opciones que pide SU cabecera (--fixed-fps N) y con su propia carpeta de usuario (APPDATA aparte): asi no se pisan entre ellas
# ni tocan las partidas guardadas de verdad. Una prueba larga con casos se reparte: "prueba_cuestas -- terreno", "prueba_cuestas -- calzo"...
# -Comparar: carpeta de otra pasada (la de antes de un cambio): dice que lineas de FALLO son nuevas.
# Las que miden milisegundos pueden fallar por ir en compania: repetir esa sola antes de darla por mala.
param([string]$Lista = "", [string[]]$Pruebas = @(), [int]$Hilos = 5, [int]$Segundos = 300, [string]$Salida = "output\pruebas_paralelo", [string]$Comparar = "")
$raiz = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $raiz "tools\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = (Get-Content (Join-Path $raiz "tools\godot_local.txt") -TotalCount 1).Trim('"') }
if (-not [IO.Path]::IsPathRooted($Salida)) { $Salida = Join-Path $raiz $Salida }
New-Item -ItemType Directory -Force $Salida | Out-Null
$cola = New-Object System.Collections.Queue
if ($Lista) { Get-Content $Lista -Encoding UTF8 | Where-Object { $_.Trim() -and $_ -notmatch '^\s*#' } | ForEach-Object { $cola.Enqueue($_.Trim()) } }
foreach ($p in $Pruebas) { foreach ($q in $p.Split(',')) { if ($q.Trim()) { $cola.Enqueue($q.Trim()) } } }
$total = $cola.Count
$vivas = @(); $filas = @(); $t0 = Get-Date
$appdata = $env:APPDATA

function Get-Fallos([string]$archivo) {
    if (-not (Test-Path $archivo)) { return @() }
    @(Select-String -Path $archivo -Pattern '^\s*FALLO[ :]' -Encoding UTF8 | ForEach-Object { $_.Line.Trim() })
}

while ($cola.Count -gt 0 -or $vivas.Count -gt 0) {
    while ($cola.Count -gt 0 -and $vivas.Count -lt $Hilos) {
        $linea = $cola.Dequeue()
        $partes = $linea -split '\s+--\s+', 2
        $n = $partes[0] -replace '\.gd$', ''
        $guion = Join-Path $raiz "herramientas\$n.gd"
        if (-not (Test-Path $guion)) { $filas += [pscustomobject]@{ Prueba = $linea; Veredicto = 'NO EXISTE'; Ok = 0; Fallos = 0; Errores = 0; S = 0; Nuevos = 0 }; continue }
        $cab = (Get-Content $guion -Encoding UTF8 -TotalCount 30) -join "`n"
        $a = @('--headless')
        if ($cab -match '--fixed-fps\s+(\d+)') { $a += '--fixed-fps', $Matches[1] }
        elseif ($cab -match 'extends "res://herramientas/escenario_base' -or $n -like 'escenario_*') { $a += '--fixed-fps', '30' }
        $a += '--path', '.', '--script', "res://herramientas/$n.gd"
        if ($partes.Count -gt 1) { $a += '--'; $a += $partes[1].Split(' ') }
        $id = ($linea -replace '[^\w]+', '_')
        $usuario = Join-Path $env:TEMP "ms_pruebas\$PID\$id"
        New-Item -ItemType Directory -Force $usuario | Out-Null
        $env:APPDATA = $usuario
        $p = Start-Process -FilePath $godot -WorkingDirectory $raiz -ArgumentList $a -RedirectStandardOutput "$Salida\$id.txt" -RedirectStandardError "$Salida\${id}_err.txt" -PassThru -NoNewWindow
        $null = $p.Handle                                  # sin esto PowerShell 5.1 pierde el codigo de salida
        $env:APPDATA = $appdata
        $vivas += [pscustomobject]@{ P = $p; Linea = $linea; Id = $id; T = Get-Date }
    }
    Start-Sleep -Milliseconds 200
    $siguen = @()
    foreach ($v in $vivas) {
        $s = ((Get-Date) - $v.T).TotalSeconds
        $cortada = $false
        if (-not $v.P.HasExited) {
            if ($s -lt $Segundos) { $siguen += $v; continue }
            $v.P.Kill(); $cortada = $true
        }
        $v.P.WaitForExit()
        $sal = "$Salida\$($v.Id).txt"
        $f = Get-Fallos $sal
        $ok = @(Select-String -Path $sal -Pattern '^\s*OK\b' -Encoding UTF8).Count
        $er = @(Select-String -Path $sal, "$Salida\$($v.Id)_err.txt" -Pattern 'SCRIPT ERROR|Parse Error' -Encoding UTF8).Count
        $nuevos = @()
        if ($Comparar) {
            # sin numeros: la misma linea con otra medida no es un fallo nuevo
            $antes = @(Get-Fallos (Join-Path $Comparar "$($v.Id).txt") | ForEach-Object { $_ -replace '[\d.,]+', '#' })
            $nuevos = @($f | Where-Object { $antes -notcontains ($_ -replace '[\d.,]+', '#') })
        }
        $ver = if ($cortada) { 'CORTADA' } elseif ($f.Count -or $er) { 'MAL' } elseif ($ok -eq 0 -and $v.P.ExitCode -ne 0) { "SALE $($v.P.ExitCode)" } else { 'BIEN' }
        $filas += [pscustomobject]@{ Prueba = $v.Linea; Veredicto = $ver; Ok = $ok; Fallos = $f.Count; Errores = $er; S = [int]$s; Nuevos = $nuevos.Count }
        foreach ($x in ($nuevos | Select-Object -First 6)) { "  NUEVO $($v.Linea): $($x.Substring(0, [Math]::Min(260, $x.Length)))" }
    }
    $vivas = $siguen
}
$filas | Sort-Object Prueba | Format-Table -AutoSize | Out-String -Width 200
$filas | Sort-Object Prueba | Export-Csv "$Salida\_resumen.csv" -NoTypeInformation -Encoding UTF8
"$total pruebas en $([int]((Get-Date) - $t0).TotalSeconds) s; mal: $(@($filas | Where-Object { $_.Veredicto -ne 'BIEN' }).Count)"
Remove-Item -Recurse -Force (Join-Path $env:TEMP "ms_pruebas\$PID") -ErrorAction SilentlyContinue
if (@($filas | Where-Object { $_.Veredicto -ne 'BIEN' }).Count) { exit 1 }
