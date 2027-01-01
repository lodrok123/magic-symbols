# gd_claude.ps1 - lanza una o varias pruebas de Godot sin ventana, en paralelo, y da el veredicto. Lo usan las sesiones de Claude.
#
#   powershell -NoProfile -ExecutionPolicy Bypass -File tools\gd_claude.ps1 prueba_a prueba_b [-ALaVez 3] [-Segundos 600] [-Importar] [-Extra "args tras --"] [-Ventana]
#
# Nombres exactos de herramientas\*.gd, con o sin ".gd". Con -SoloPlan no lanza nada: dice con que opciones lanzaria cada una.
#
# Por que existe, teniendo prueba_una.cmd y pruebas.cmd: aquellos son para Pablo (ventana, pausa, todo en fila). Una sesion necesita varias pruebas
# a la vez, sin pisarse las salidas, con los fps que pide CADA una y sin escribir nada dentro del repo (otra sesion puede estar trabajando en el).
# El VEREDICTO no se calcula aqui: se le pide a resumen_prueba.ps1, que es quien tiene las reglas buenas. Aqui solo se anade lo que su modo -Una
# no puede saber: el codigo de salida de Godot, los cuelgues y la cuarentena.
#
# Codigo de salida: 0 solo si todo es BIEN, SALTADA o CONOCIDA.
param(
    [Parameter(Position = 0, ValueFromRemainingArguments = $true)][string[]]$Pruebas,
    [int]$ALaVez = 3,
    [int]$Segundos = 600,
    [switch]$Importar,
    [string]$Extra = "",
    [switch]$Ventana,
    [switch]$SoloPlan
)
# Las sesiones leen la salida por una tuberia: sin esto los acentos llegan rotos.
try { [Console]::OutputEncoding = New-Object System.Text.UTF8Encoding($false) } catch {}

$raiz = Split-Path -Parent $PSScriptRoot
$carpetaPruebas = Join-Path $raiz 'herramientas'
$resumen = Join-Path $PSScriptRoot 'resumen_prueba.ps1'
if ($ALaVez -lt 1) { $ALaVez = 1 }

# ---- Godot: el de godot_local.txt si existe aqui (puede traer la ruta del otro ordenador); si no, el de tools\. No se corrige el archivo. ----
function Buscar-Godot {
    $local = Join-Path $PSScriptRoot 'godot_local.txt'
    if (Test-Path -LiteralPath $local) {
        $ruta = "$(Get-Content -LiteralPath $local -TotalCount 1)".Replace('"', '').Trim()
        if ($ruta -ne '') {
            if (-not [IO.Path]::IsPathRooted($ruta)) { $ruta = Join-Path $raiz $ruta }
            if (Test-Path -LiteralPath $ruta -PathType Leaf) { return $ruta }
        }
    }
    $porDefecto = Join-Path $PSScriptRoot 'Godot_v4.7.2-stable_win64.exe'
    if (Test-Path -LiteralPath $porDefecto) { return $porDefecto }
    return $null
}

# ---- Nombres parecidos (para un nombre mal escrito): distancia de edicion, y antes los que contienen el texto. ----
function Distancia([string]$a, [string]$b) {
    $ant = @(0..$b.Length)
    for ($i = 1; $i -le $a.Length; $i++) {
        $act = New-Object int[] ($b.Length + 1)
        $act[0] = $i
        for ($j = 1; $j -le $b.Length; $j++) {
            $coste = 1
            if ($a[$i - 1] -eq $b[$j - 1]) { $coste = 0 }
            $act[$j] = [Math]::Min([Math]::Min($act[$j - 1] + 1, $ant[$j] + 1), $ant[$j - 1] + $coste)
        }
        $ant = $act
    }
    return $ant[$b.Length]
}
function Parecidos([string]$nombre, [string[]]$todos) {
    $n = $nombre.ToLowerInvariant()
    # Puntuar 1100 nombres a distancia de edicion tarda; primero se descartan los que no comparten ningun trozo ni tienen largo parecido.
    $trozos = @($n -split '_' | Where-Object { $_.Length -ge 4 -and $_ -ne 'prueba' -and $_ -ne 'escenario' })
    $candidatos = @($todos | Where-Object { $c = $_; ([Math]::Abs($c.Length - $n.Length) -le 3) -or @($trozos | Where-Object { $c.Contains($_) }).Count -gt 0 })
    $puntuados = foreach ($c in $candidatos) {
        $d = Distancia $n $c.ToLowerInvariant()
        if ($c.Contains($n) -or $n.Contains($c)) { $d = [Math]::Min($d, 2) }
        [pscustomobject]@{ Nombre = $c; D = $d }
    }
    return @($puntuados | Where-Object { $_.D -le [Math]::Max(4, [int]($n.Length / 2)) } | Sort-Object D, Nombre | Select-Object -First 5 | ForEach-Object { $_.Nombre })
}

# ---- Cabecera: las lineas de comentario del principio, hasta 40 (la misma logica que resumen_prueba.ps1). ----
function Leer-Cabecera([string]$archivo) {
    $sigue = $true
    return @(Get-Content -LiteralPath $archivo -TotalCount 40 -Encoding UTF8 | ForEach-Object {
            if ($sigue -and $_ -notmatch '^\s*(#|extends\b|class_name\b|@tool\b|$)') { $sigue = $false }
            if ($sigue) { $_ }
        })
}

# Un escenario puede heredar de la base a traves de otro escenario: se sigue la cadena de "extends".
function Hereda-DeBase([string]$archivo) {
    for ($i = 0; $i -lt 5; $i++) {
        $m = Select-String -LiteralPath $archivo -Pattern '^extends\s+"res://([^"]+\.gd)"' -Encoding UTF8 | Select-Object -First 1
        if (-not $m) { return $false }
        $padre = $m.Matches[0].Groups[1].Value
        if ($padre -eq 'herramientas/escenario_base.gd') { return $true }
        $archivo = Join-Path $raiz $padre
        if (-not (Test-Path -LiteralPath $archivo)) { return $false }
    }
    return $false
}

# ---- Como hay que lanzar UNA prueba: fps fijos o reloj real, y si pide ventana. ----
# Manda la linea de orden de la cabecera que nombra a ESTA prueba. Las cabeceras tambien citan --fixed-fps en prosa o en ordenes de otros scripts,
# y ponerlo de mas da fallos falsos (prueba_reglas_glifos mide con reloj real).
function Plan-De([string]$nombre) {
    $archivo = Join-Path $carpetaPruebas "$nombre.gd"
    $cabecera = Leer-Cabecera $archivo
    $propio = '(?i)(?<![\w])' + [regex]::Escape($nombre) + '\.gd\b'
    $ordenes = @($cabecera | Where-Object { $_ -match $propio -and $_ -match '(--script|\s-s\s|--path|--headless)' })
    # Si hay varias (una sin ventana y otra para sacar fotos), vale la de sin ventana. turno.py lanza sin ventana salvo con --ventana.
    $sinVentana = @($ordenes | Where-Object { $_ -match '--headless|headless vale' -or ($_ -match 'turno\.py' -and $_ -notmatch '--ventana') })
    $orden = $null
    if ($sinVentana.Count -gt 0) { $orden = $sinVentana[0] } elseif ($ordenes.Count -gt 0) { $orden = $ordenes[0] }

    $plan = [pscustomobject]@{ Nombre = $nombre; Fps = 0; PideVentana = $false; Driver = ''; VentanaOpc = @(); Orden = '' }
    if ($orden) {
        $plan.Orden = ($orden -replace '^\s*#+\s*', '').Trim()
        # "prueba_una.cmd <nombre>" o "pruebas.cmd" en la cabecera dicen que tambien corre sin ventana: la orden con ventana es solo para mirar.
        $tambienSin = @($cabecera | Where-Object { $_ -match ('prueba_una\.cmd\s+' + [regex]::Escape($nombre) + '\b') -or $_ -match 'pruebas\.cmd\s+solo\b' }).Count -gt 0
        $plan.PideVentana = ($sinVentana.Count -eq 0) -and (-not $tambienSin)
        if ($orden -match '--fixed-fps[ =](\d+)') { $plan.Fps = [int]$Matches[1] }
        if ($orden -match '--rendering-driver[ =](\S+)') { $plan.Driver = $Matches[1].Trim('`') }
        foreach ($o in '--resolution', '--position') { if ($orden -match ($o + '[ =]([-\dx,]+)')) { $plan.VentanaOpc += @($o, $Matches[1]) } }
    }
    else {
        # Sin linea de orden propia vale lo que diga la prosa, menos las lineas que son de OTRO script.
        foreach ($l in $cabecera) {
            if ($l -match '[\w]+\.gd\b' -and $l -notmatch $propio) { continue }
            if ($l -match '--fixed-fps[ =](\d+)') { $plan.Fps = [int]$Matches[1]; break }
        }
    }
    if ($plan.Fps -eq 0 -and ($nombre -like 'escenario_*' -or (Hereda-DeBase $archivo))) { $plan.Fps = 30 }
    return $plan
}

function Argumentos($plan) {
    $a = @()
    if (-not $Ventana) { $a += '--headless' }
    else {
        if ($plan.Driver -ne '') { $a += @('--rendering-driver', $plan.Driver) }
        $a += $plan.VentanaOpc
    }
    if ($plan.Fps -gt 0) { $a += @('--fixed-fps', "$($plan.Fps)") }
    $a += @('--path', '.', '--script', "res://herramientas/$($plan.Nombre).gd")
    $linea = $a -join ' '
    if ($Extra -ne '') { $linea += " -- $Extra" }       # tal cual: asi se pueden pasar comillas dentro de -Extra
    return $linea
}

# ---- Archivos .gd que git da como modificados o sin seguir. --no-optional-locks: no tocar el indice mientras otra sesion trabaja. ----
function Gd-AMedias {
    $sucios = @{}
    Push-Location $raiz
    try {
        foreach ($l in @(git --no-optional-locks -c core.quotepath=off status --porcelain --untracked-files=all 2>$null)) {
            if ($l.Length -lt 4) { continue }
            $ruta = ($l.Substring(3) -split ' -> ')[-1].Trim('"')
            if ($ruta.EndsWith('.gd')) { $sucios[$ruta] = $true }
        }
    }
    finally { Pop-Location }
    return $sucios
}

# ---- Veredicto de una prueba acabada: se junta stdout + stderr, se pregunta a resumen_prueba.ps1 y se anade lo que el no ve. ----
function Evaluar($t) {
    $lineas = @()
    foreach ($f in $t.Out, $t.Err) { if (Test-Path -LiteralPath $f) { $lineas += @(Get-Content -LiteralPath $f -Encoding UTF8) } }
    $junto = Join-Path $carpeta "$($t.Nombre).txt"
    [IO.File]::WriteAllLines($junto, [string[]]$lineas)
    Remove-Item -LiteralPath $t.Out, $t.Err -ErrorAction SilentlyContinue

    $dicho = @(& $resumen -Una -Archivo $junto)
    $veredicto = 'SIN RESULTADO'; $fallos = $null; $errores = $null
    $m = $dicho | Select-String -Pattern '^RESULTADO: (.+?) - (.*)$' | Select-Object -First 1
    if ($m) {
        $veredicto = $m.Matches[0].Groups[1].Value
        $resto = $m.Matches[0].Groups[2].Value
        if ($veredicto -ne 'SIN RESULTADO') {
            if ($resto -match '(\d+) fallos') { $fallos = [int]$Matches[1] }
            if ($resto -match '(\d+) errores de codigo') { $errores = [int]$Matches[1] }
            if ($veredicto -eq 'SALTADA') { $fallos = 0 }
        }
    }
    $patronError = 'SCRIPT ERROR|Parse Error|Compile Error|Failed to load script'
    if ($errores -eq $null) { $errores = @($lineas | Where-Object { $_ -match $patronError }).Count }

    $nota = ''
    if ($t.Colgada) {
        # Regla 7: colgada es SIN RESULTADO aunque hubiera impreso "FALLOS: 0"; si ya habia fallos a la vista, son fallos.
        if ($fallos -gt 0) { $veredicto = 'MAL (SIN FINAL)' } else { $veredicto = 'SIN RESULTADO'; $fallos = $null }
        $nota = "parada por tiempo a los $Segundos s"
    }
    elseif (($veredicto -eq 'BIEN' -or $veredicto -eq 'SALTADA') -and $t.Codigo -ne $null -and $t.Codigo -ne 0) {
        $veredicto = "MAL (SALE CON $($t.Codigo))"; $fallos = 1
    }
    if ($cuarentena.ContainsKey($t.Nombre)) {
        if ($veredicto -like 'MAL*' -or $veredicto -eq 'SIN RESULTADO') { $veredicto = "CONOCIDA: $veredicto"; $nota = (@($nota, "cuarentena: $($cuarentena[$t.Nombre])") | Where-Object { $_ }) -join '; ' }
        elseif ($veredicto -eq 'BIEN') { $nota = 'pasa: sacarla de tools\pruebas_cuarentena.txt' }
    }

    $ok = @($lineas | Where-Object { $_ -cmatch '^\s*OK\b' }).Count
    $textoFallos = '-'
    if ($fallos -ne $null) { $textoFallos = "$fallos" }
    $fps = 'reloj real'
    if ($t.Plan.Fps -gt 0) { $fps = "$($t.Plan.Fps)" }
    Write-Output ("{0}  {1}  fallos={2} ok={3} errores={4} {5}s fps={6}" -f $t.Nombre, $veredicto, $textoFallos, $ok, $errores, [int]$t.Reloj.Elapsed.TotalSeconds, $fps)
    if ($nota) { Write-Output "   ($nota)" }

    if ($veredicto -ne 'BIEN' -and $veredicto -ne 'SALTADA') {
        $utiles = New-Object System.Collections.Generic.List[string]
        $trasError = $false
        foreach ($l in $lineas) {
            if ($l -cmatch '^\s*FALLO[ :]') { $utiles.Add($l); $trasError = $false }
            elseif ($l -match "$patronError|Program crashed|signal 11") { $utiles.Add($l); $trasError = $true }
            elseif ($trasError -and $l -match '^\s+at:') { $utiles.Add($l); $trasError = $false }
        }
        if ($utiles.Count -eq 0) { $lineas | Select-Object -Last 6 | ForEach-Object { $utiles.Add($_) } }
        $utiles | Select-Object -First 12 | ForEach-Object { Write-Output ("   " + $_.Substring(0, [Math]::Min(300, $_.Length))) }
        if ($utiles.Count -gt 12) { Write-Output "   ... y $($utiles.Count - 12) lineas mas en $junto" }
    }
    elseif ($veredicto -eq 'SALTADA') { $lineas | Where-Object { $_ -cmatch '^\s*SALTADA:' } | Select-Object -First 1 | ForEach-Object { Write-Output "   $_" } }

    # Un error de codigo en un archivo a medio editar (quiza por otra sesion) no es todavia un resultado.
    if ($errores -gt 0) {
        $sucios = Gd-AMedias
        $senalados = @{}
        $enError = $false
        foreach ($l in $lineas) {
            if ($l -match $patronError) { $enError = $true }
            elseif ($l -notmatch '^\s+(at:|GDScript backtrace|\[\d+\])') { $enError = $false }
            if ($enError) { foreach ($r in [regex]::Matches($l, 'res://([^:"''()]+\.gd)')) { $p = $r.Groups[1].Value; if ($sucios.ContainsKey($p)) { $senalados[$p] = $true } } }
        }
        if ($senalados.Count -gt 0) { Write-Output ("   AVISO: a medio editar segun git (puede ser de otra sesion): " + (($senalados.Keys | Sort-Object) -join ', ') + ". Repetir antes de dar el resultado por bueno.") }
    }
    $t.Veredicto = $veredicto
}

# ================================================================================================================================
$todos = @(Get-ChildItem -LiteralPath $carpetaPruebas -Filter '*.gd' | ForEach-Object { $_.BaseName })
$pedidas = @($Pruebas | ForEach-Object { $_ -split '[,; ]+' } | Where-Object { $_ -ne '' } | ForEach-Object { ($_ -replace '^.*[\\/]', '') -replace '\.gd$', '' })
if ($pedidas.Count -eq 0) {
    Write-Output 'Uso: tools\gd_claude.ps1 prueba_a [prueba_b ...] [-ALaVez 3] [-Segundos 600] [-Importar] [-Extra "args"] [-Ventana] [-SoloPlan]'
    exit 2
}
$todoBien = $true
$planes = @()
$vistas = @{}
foreach ($n in $pedidas) {
    $real = $todos | Where-Object { $_ -eq $n } | Select-Object -First 1
    if (-not $real) {
        $todoBien = $false
        $s = Parecidos $n $todos
        $texto = 'no hay nombres parecidos'
        if ($s.Count -gt 0) { $texto = 'parecidos: ' + ($s -join ', ') }
        Write-Output "$n  NO EXISTE en herramientas\ ($texto)"
        continue
    }
    if ($vistas.ContainsKey($real)) { continue }      # dos veces la misma se pisarian la salida
    $vistas[$real] = $true
    $planes += Plan-De $real
}

if ($SoloPlan) {
    foreach ($p in $planes) {
        if ($p.PideVentana -and -not $Ventana) { Write-Output "$($p.Nombre)  PIDE VENTANA: $($p.Orden)" }
        else { Write-Output "$($p.Nombre)  $(Argumentos $p)" }
    }
    if ($todoBien) { exit 0 } else { exit 1 }
}

$cola = New-Object System.Collections.Queue
foreach ($p in $planes) {
    if ($p.PideVentana -and -not $Ventana) {
        $todoBien = $false
        Write-Output "$($p.Nombre)  PIDE VENTANA (no se lanza sin -Ventana)"
        Write-Output "   orden de su cabecera: $($p.Orden)"
    }
    else { $cola.Enqueue($p) }
}
if ($cola.Count -eq 0 -and -not $Importar) { if ($todoBien) { exit 0 } else { exit 1 } }

$godot = Buscar-Godot
if (-not $godot) { Write-Output 'No encuentro Godot: ni la ruta de tools\godot_local.txt ni tools\Godot_v4.7.2-stable_win64.exe.'; exit 2 }

# Carpeta propia por ejecucion, fuera del repo: dos sesiones a la vez no se pisan (ver regla 0 de resumen_prueba.ps1).
$carpeta = Join-Path ([IO.Path]::GetTempPath()) ("ms_pruebas\{0}_{1}" -f (Get-Date -Format 'yyyyMMdd_HHmmss'), $PID)
New-Item -ItemType Directory -Force $carpeta | Out-Null

$cuarentena = @{}
$archCuar = Join-Path $PSScriptRoot 'pruebas_cuarentena.txt'
if (Test-Path -LiteralPath $archCuar) {
    Get-Content -LiteralPath $archCuar -Encoding UTF8 | ForEach-Object { $_.Trim() } | Where-Object { $_ -ne '' -and -not $_.StartsWith('#') } | ForEach-Object {
        $trozos = @($_ -split ';')
        $cuarentena[$trozos[0].Trim()] = (@($trozos | Select-Object -Skip 1 | ForEach-Object { $_.Trim() }) -join '; ')
    }
}

# Solo se paran procesos lanzados aqui (con sus hijos): hay Godot de otras sesiones abiertos.
function Parar($proceso) {
    if ($proceso -and -not $proceso.HasExited) {
        & taskkill.exe /PID $proceso.Id /T /F 2>$null | Out-Null
        $null = $proceso.WaitForExit(10000)
    }
}

$enMarcha = New-Object System.Collections.ArrayList
$hechas = @()
try {
    if ($Importar) {
        $p = Start-Process -FilePath $godot -WorkingDirectory $raiz -ArgumentList '--headless --path . --import' -NoNewWindow -PassThru `
            -RedirectStandardOutput (Join-Path $carpeta '_importar.txt') -RedirectStandardError (Join-Path $carpeta '_importar_err.txt')
        $null = $p.Handle
        [void]$enMarcha.Add([pscustomobject]@{ Proceso = $p })
        if (-not $p.WaitForExit([Math]::Max($Segundos, 600) * 1000)) { Parar $p; Write-Output 'IMPORTAR: parado por tiempo'; $todoBien = $false }
        elseif ($p.ExitCode -ne 0) { Write-Output "IMPORTAR: Godot salio con $($p.ExitCode) (ver $carpeta\_importar_err.txt)"; $todoBien = $false }
        $enMarcha.Clear()
    }
    $avisadaRam = $false
    while ($cola.Count -gt 0 -or $enMarcha.Count -gt 0) {
        while ($cola.Count -gt 0 -and $enMarcha.Count -lt $ALaVez) {
            # Con poca RAM libre no se arranca otra mientras quede alguna en marcha (si no hay ninguna, se arranca: si no, no acabaria nunca).
            if ($enMarcha.Count -gt 0 -and (Get-CimInstance Win32_OperatingSystem).FreePhysicalMemory -lt (4 * 1MB)) {
                if (-not $avisadaRam) { Write-Output '(menos de 4 GB de RAM libre: se espera a que acabe alguna antes de arrancar otra)'; $avisadaRam = $true }
                break
            }
            $plan = $cola.Dequeue()
            $t = [pscustomobject]@{ Nombre = $plan.Nombre; Plan = $plan; Proceso = $null; Reloj = $null; Colgada = $false; Codigo = $null; Veredicto = ''
                Out = (Join-Path $carpeta "$($plan.Nombre).stdout"); Err = (Join-Path $carpeta "$($plan.Nombre).stderr") }
            $t.Proceso = Start-Process -FilePath $godot -WorkingDirectory $raiz -ArgumentList (Argumentos $plan) -NoNewWindow -PassThru `
                -RedirectStandardOutput $t.Out -RedirectStandardError $t.Err
            $null = $t.Proceso.Handle      # sin tocar el Handle antes de que acabe, ExitCode sale vacio en PowerShell 5.1
            $t.Reloj = [Diagnostics.Stopwatch]::StartNew()
            [IO.File]::AppendAllText((Join-Path $carpeta 'pids.txt'), "$($t.Proceso.Id) $($plan.Nombre)`r`n")
            [void]$enMarcha.Add($t)
        }
        Start-Sleep -Milliseconds 300
        foreach ($t in @($enMarcha)) {
            if ($t.Proceso.HasExited) { $t.Reloj.Stop(); try { $t.Codigo = $t.Proceso.ExitCode } catch {} }
            elseif ($t.Reloj.Elapsed.TotalSeconds -ge $Segundos) { Parar $t.Proceso; $t.Reloj.Stop(); $t.Colgada = $true }
            else { continue }
            $enMarcha.Remove($t)
            Evaluar $t
            $hechas += $t
        }
    }
}
finally {
    # Si se corta a medias (Ctrl+C, un error del guion), no se dejan Godot huerfanos comiendo RAM.
    foreach ($t in @($enMarcha)) { Parar $t.Proceso }
}

foreach ($t in $hechas) { if ($t.Veredicto -ne 'BIEN' -and $t.Veredicto -ne 'SALTADA' -and $t.Veredicto -notlike 'CONOCIDA*') { $todoBien = $false } }
Write-Output "Salidas completas: $carpeta"
if ($todoBien) { exit 0 } else { exit 1 }
