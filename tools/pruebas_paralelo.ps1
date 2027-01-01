# Pasa varias pruebas de Godot A LA VEZ y resume OK / FALLO / errores (26/12/2026).
#   powershell -NoProfile -File tools\pruebas_paralelo.ps1 [-Lista tools\pruebas_rapidas.txt] [-Pruebas a,b,"prueba_cuestas -- terreno"] [-Hilos 5] [-Segundos 300] [-Salida output\pruebas_paralelo] [-Comparar carpeta] [-Area magia,objetos] [-SinCuarentena] [-SoloListar]
#   ... -Area magia                        las pruebas de un area (tools\pruebas_areas.tsv, de tools\catalogo_pruebas.py): nucleo, mundo, magia, objetos,
#                                          enemigos, jugador, vfx, ui, presentacion, niveles, herramientas. No se combina con -Lista ni -Pruebas.
#   ... -Area magia,objetos -Comparar X    varias areas, comparando con otra pasada
#   ... -SinCuarentena                     deja fuera las de tools\pruebas_cuarentena.txt (vale con -Area, -Lista o -Pruebas)
#   ... -SoloListar                        imprime lo que lanzaria y sale, sin lanzar Godot
# Cada prueba va con las opciones que pide SU cabecera (--fixed-fps N) y con su propia carpeta de usuario (APPDATA aparte): asi no se pisan entre ellas
# ni tocan las partidas guardadas de verdad. Una prueba larga con casos se reparte: "prueba_cuestas -- terreno", "prueba_cuestas -- calzo"...
# -Comparar: carpeta de otra pasada (la de antes de un cambio): dice que lineas de FALLO son nuevas.
# Veredicto, por orden: CORTADA (paso de -Segundos); MAL (lineas FALLO, errores de script o cuenta declarada mayor que 0); SALE n (codigo de salida n
# distinto de 0, tenga o no lineas OK); BIEN.
# Cuenta declarada: hay pruebas sin lineas FALLO que acaban en "FALLOS: 3", "927 fallos", "fallos=2"... Se lee la ULTIMA linea de la salida que acaba en
# una cuenta de fallos y no empieza por OK, FALLO (con espacio) ni AVISO; la columna Fallos es la mayor entre las lineas FALLO contadas y esa cuenta.
# Errores a proposito: una prueba que provoca n errores rojos del motor imprime "ERRORES ESPERADOS: n". La columna Errores cuenta solo los que pasan de n;
# si salen menos de n el veredicto es MAL (se esperaba un error que no ha salido).
# Columna Sale: el codigo de salida de Godot (vacio si se corto o no existe la prueba).
# Las que miden milisegundos pueden fallar por ir en compania: repetir esa sola antes de darla por mala.
param([string]$Lista = "", [string[]]$Pruebas = @(), [int]$Hilos = 5, [int]$Segundos = 300, [string]$Salida = "output\pruebas_paralelo", [string]$Comparar = "", [string[]]$Area = @(), [switch]$SinCuarentena, [switch]$SoloListar)
$raiz = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $raiz "tools\Godot_v4.7.2-stable_win64.exe"
if (-not (Test-Path $godot)) { $godot = (Get-Content (Join-Path $raiz "tools\godot_local.txt") -TotalCount 1).Trim('"') }
if (-not [IO.Path]::IsPathRooted($Salida)) { $Salida = Join-Path $raiz $Salida }
if ($Area.Count -and ($Lista -or $Pruebas.Count)) { Write-Host "ERROR: -Area no se combina con -Lista ni con -Pruebas: elige una forma de decir que se lanza."; exit 2 }
if (-not $SoloListar) { New-Item -ItemType Directory -Force $Salida | Out-Null }
$cola = New-Object System.Collections.Queue
if ($Lista) { Get-Content $Lista -Encoding UTF8 | Where-Object { $_.Trim() -and $_ -notmatch '^\s*#' } | ForEach-Object { $cola.Enqueue($_.Trim()) } }
foreach ($p in $Pruebas) { foreach ($q in $p.Split(',')) { if ($q.Trim()) { $cola.Enqueue($q.Trim()) } } }
if ($Area.Count) {
    $tsv = Join-Path $raiz "tools\pruebas_areas.tsv"
    if (-not (Test-Path $tsv)) { Write-Host "ERROR: falta tools\pruebas_areas.tsv; lanza  python -X utf8 tools/catalogo_pruebas.py"; exit 2 }
    $catalogo = @(Get-Content $tsv -Encoding UTF8 | Select-Object -Skip 1 | Where-Object { $_ } | ForEach-Object { $c = $_.Split("`t"); [pscustomobject]@{ Prueba = $c[0]; Area = $c[1] } })
    $hay = @($catalogo | ForEach-Object { $_.Area } | Sort-Object -Unique)
    $pedidas = @($Area | ForEach-Object { $_.Split(',') } | ForEach-Object { $_.Trim() } | Where-Object { $_ })
    $malas = @($pedidas | Where-Object { $hay -notcontains $_ })
    if ($malas.Count -or -not $pedidas.Count) { Write-Host "ERROR: area desconocida: $($malas -join ', '). Hay: $($hay -join ', ')"; exit 2 }
    $catalogo | Where-Object { $pedidas -contains $_.Area } | ForEach-Object { $cola.Enqueue($_.Prueba) }
    # una prueba nueva que aun no esta en el catalogo no saldria por ningun area: avisar
    $sin = @(Get-ChildItem (Join-Path $raiz "herramientas\*.gd") | Where-Object { $_.BaseName -match '^(prueba|escenario)_' -and $_.BaseName -ne 'escenario_base' -and @($catalogo.Prueba) -notcontains $_.BaseName })
    if ($sin.Count) { Write-Host "AVISO: $($sin.Count) pruebas no estan en el catalogo (relanza tools/catalogo_pruebas.py): $(($sin | Select-Object -First 5 | ForEach-Object { $_.BaseName }) -join ', ')" }
}
# 27/12/2026: sin -Lista, -Pruebas ni -Area se lanzan TODAS (antes no lanzaba ninguna y salia con 0, como si todo fuera bien)
if (-not $Lista -and -not $Pruebas.Count -and -not $Area.Count) {
    Get-ChildItem (Join-Path $raiz "herramientas\*.gd") | Where-Object { $_.BaseName -match '^(prueba|escenario)_' -and $_.BaseName -ne 'escenario_base' } | Sort-Object Name | ForEach-Object { $cola.Enqueue($_.BaseName) }
}
if ($SinCuarentena) {
    $fuera = @(Get-Content (Join-Path $raiz "tools\pruebas_cuarentena.txt") -Encoding UTF8 | Where-Object { $_.Trim() -and $_ -notmatch '^\s*#' } | ForEach-Object { $_.Split(';')[0].Trim() })
    $quedan = @($cola.ToArray() | Where-Object { $fuera -notcontains (($_ -split '\s+--\s+', 2)[0] -replace '\.gd$', '') })
    $cola.Clear(); $quedan | ForEach-Object { $cola.Enqueue($_) }
}
$total = $cola.Count
if ($SoloListar) { $cola.ToArray(); "$total pruebas (no se ha lanzado nada)"; exit 0 }
$vivas = @(); $filas = @(); $t0 = Get-Date
$appdata = $env:APPDATA

function Get-Fallos([string]$archivo) {
    if (-not (Test-Path $archivo)) { return @() }
    @(Select-String -Path $archivo -Pattern '^\s*FALLO[ :]' -Encoding UTF8 | ForEach-Object { $_.Line.Trim() })
}

# La cuenta de fallos que la propia prueba declara al final (0 si no declara ninguna).
function Get-Cuenta([string]$archivo) {
    if (-not (Test-Path $archivo)) { return 0 }
    $formas = @(
        '\bFALLOS\s*[:\s]\s*(\d+)$',              # FALLOS: 3, FALLOS 2, TOTAL DE FALLOS: 0, RUTAS 160 FALLOS 0
        '\b(\d+)\s+fallos?(\(s\))?\.?$',            # 927 fallos, 68 bien, 0 fallos, 0 fallo(s)
        '\bfallos\s*=\s*(\d+)$',                     # RESULTADO ok=34 fallos=0
        '\((\d+)\s+fallos?(\(s\))?\)\.?$'              # RESULTADO: BIEN (0 fallos)
    )
    $lineas = @(Get-Content -LiteralPath $archivo -Encoding UTF8)
    for ($i = $lineas.Count - 1; $i -ge 0; $i--) {
        $t = ([string]$lineas[$i]).Trim()
        if ($t -match '^(OK\b|FALLO\s|AVISO)') { continue }
        foreach ($f in $formas) {
            if ($t -match $f) { return [int]$Matches[1] }
        }
    }
    return 0
}

while ($cola.Count -gt 0 -or $vivas.Count -gt 0) {
    while ($cola.Count -gt 0 -and $vivas.Count -lt $Hilos) {
        $linea = $cola.Dequeue()
        $partes = $linea -split '\s+--\s+', 2
        $n = $partes[0] -replace '\.gd$', ''
        $guion = Join-Path $raiz "herramientas\$n.gd"
        if (-not (Test-Path $guion)) { $filas += [pscustomobject]@{ Prueba = $linea; Veredicto = 'NO EXISTE'; Ok = 0; Fallos = 0; Errores = 0; S = 0; Nuevos = 0; Sale = '' }; continue }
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
        $esperados = 0
        $m = Select-String -Path $sal -Pattern '^\s*ERRORES ESPERADOS:\s*(\d+)\s*$' -Encoding UTF8 | Select-Object -Last 1
        if ($m) { $esperados = [int]$m.Matches[0].Groups[1].Value }
        $faltan = ($er -lt $esperados)
        $er = [Math]::Max(0, $er - $esperados)
        $nuevos = @()
        if ($Comparar) {
            # sin numeros: la misma linea con otra medida no es un fallo nuevo
            $antes = @(Get-Fallos (Join-Path $Comparar "$($v.Id).txt") | ForEach-Object { $_ -replace '[\d.,]+', '#' })
            $nuevos = @($f | Where-Object { $antes -notcontains ($_ -replace '[\d.,]+', '#') })
        }
        $cuenta = Get-Cuenta $sal
        $sale = if ($cortada) { '' } else { $v.P.ExitCode }
        $ver = if ($cortada) { 'CORTADA' } elseif ($f.Count -or $er -or $faltan -or $cuenta -gt 0) { 'MAL' } elseif ($v.P.ExitCode -ne 0) { "SALE $($v.P.ExitCode)" } else { 'BIEN' }
        $filas += [pscustomobject]@{ Prueba = $v.Linea; Veredicto = $ver; Ok = $ok; Fallos = [Math]::Max($f.Count, $cuenta); Errores = $er; S = [int]$s; Nuevos = $nuevos.Count; Sale = $sale }
        foreach ($x in ($nuevos | Select-Object -First 6)) { "  NUEVO $($v.Linea): $($x.Substring(0, [Math]::Min(260, $x.Length)))" }
    }
    $vivas = $siguen
}
$filas | Sort-Object Prueba | Format-Table -AutoSize | Out-String -Width 200
$filas | Sort-Object Prueba | Export-Csv "$Salida\_resumen.csv" -NoTypeInformation -Encoding UTF8
"$total pruebas en $([int]((Get-Date) - $t0).TotalSeconds) s; mal: $(@($filas | Where-Object { $_.Veredicto -ne 'BIEN' }).Count)"
Remove-Item -Recurse -Force (Join-Path $env:TEMP "ms_pruebas\$PID") -ErrorAction SilentlyContinue
if (@($filas | Where-Object { $_.Veredicto -ne 'BIEN' }).Count) { exit 1 }
