param([switch]$SoloQuimica,[switch]$SoloViento,[switch]$SoloPuentes,[switch]$SoloMontana,[switch]$SoloCargas,[switch]$SoloFundicion,[switch]$SoloViaducto,[switch]$SoloInteracciones,[switch]$SoloValle,[switch]$SoloTaller,[switch]$SoloSantuario,[switch]$SoloRebobinado,[switch]$SoloMolino,[switch]$SoloCamaras)
$ErrorActionPreference = 'Stop'
if ($PSBoundParameters.Values.Where({ $_ }).Count -gt 1) { throw 'Elige solo una batería parcial.' }
$raiz = Split-Path (Split-Path $PSScriptRoot -Parent) -Parent
$motor = Join-Path $raiz 'tools\Godot_v4.7.2-stable_win64.exe'
if (!(Test-Path -LiteralPath $motor)) { throw "Falta Godot. Extrae el ZIP completo en C:\MS." }
$nombre = 'Fisica-' + (Get-Date -Format 'yyyyMMdd-HHmmss') + '-' + $PID
$destino = Join-Path $raiz 'Resultados'
$sesion = Join-Path $destino $nombre
$datos = Join-Path $sesion 'informe'
New-Item -ItemType Directory -Path $datos -Force | Out-Null
New-Item -ItemType File -Path (Join-Path $destino '.gdignore') -Force | Out-Null
$tabla = @()
$medidas = @()
$plan = @()
foreach ($caso in 'prueba_balsa_fisica','prueba_cobertura_vapor','prueba_materia_propiedades','prueba_materia_reactivos','prueba_agua_sim','prueba_agua_vapor_completo','prueba_flotador','prueba_conjuntos_mecanicos','escenario_embarcadero','escenario_embarcadero_extendido') {
    $fps = if ($caso.StartsWith('escenario')) {15} else {60}
    $plan += @{ruta=$caso; fps=$fps; hz=60}
}
foreach ($hz in 30,60,120) {
    foreach ($caso in 'carga','bisagras','transmision') {
        $plan += @{ruta="fisica_pc2/$caso"; fps=$hz; hz=$hz}
    }
}
1..2 | ForEach-Object { $plan += @{ruta='prueba_agua_sim'; fps=60; hz=60} }
if ($SoloQuimica) { $plan = @() }
foreach ($q in 1..8) {
    $plan += @{ruta='fisica_pc2/quimica'; fps=60; hz=60; caso=('Q{0:D2}' -f $q)}
}
if ($SoloViento) { $plan = @() }
if (!$SoloQuimica) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/viento'; fps=$hz; hz=$hz}
    }
}
if ($SoloPuentes) { $plan = @() }
if (!$SoloQuimica -and !$SoloViento) {
    $plan += @{ruta='prueba_caminos'; fps=60; hz=60}
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/puentes'; fps=$hz; hz=$hz}
    }
}
if ($SoloMontana) { $plan = @() }
if (!$SoloQuimica -and !$SoloViento -and !$SoloPuentes) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/montana'; fps=$hz; hz=$hz}
    }
}
if ($SoloCargas) {
    $plan = @($plan | Where-Object { $_.ruta -in 'prueba_flotador','prueba_conjuntos_mecanicos' })
}
if ($SoloFundicion) { $plan = @() }
if (!$SoloQuimica -and !$SoloViento -and !$SoloPuentes -and !$SoloMontana -and !$SoloCargas) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/fundicion'; fps=$hz; hz=$hz}
    }
}
if ($SoloViaducto) { $plan = @() }
if (!$SoloQuimica -and !$SoloViento -and !$SoloPuentes -and !$SoloMontana -and !$SoloCargas -and !$SoloFundicion) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/viaducto'; fps=$hz; hz=$hz}
    }
}
if ($SoloInteracciones) { $plan = @() }
if ($SoloInteracciones -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/interacciones'; fps=$hz; hz=$hz}
    }
}
if ($SoloValle) { $plan = @() }
if ($SoloValle -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/valle'; fps=$hz; hz=$hz}
    }
}
if ($SoloTaller) { $plan = @() }
if ($SoloTaller -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/taller'; fps=$hz; hz=$hz}
    }
}
if ($SoloSantuario) { $plan = @() }
if ($SoloSantuario -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/santuario'; fps=$hz; hz=$hz}
    }
}
if ($SoloRebobinado) { $plan = @() }
if ($SoloRebobinado -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/rebobinado'; fps=$hz; hz=$hz}
    }
}
if ($SoloMolino) { $plan = @() }
if ($SoloMolino -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/molino'; fps=$hz; hz=$hz}
    }
}
if ($SoloCamaras) { $plan = @() }
if ($SoloCamaras -or $PSBoundParameters.Values.Where({ $_ }).Count -eq 0) {
    foreach ($hz in 30,60,120) {
        $plan += @{ruta='fisica_pc2/camaras'; fps=$hz; hz=$hz}
    }
}
$i = 0
foreach ($t in $plan) {
    $i++
    $id = '{0:D2}-{1}-{2}' -f $i,($t.ruta -replace '/','-'),$t.hz
    $env:MS_HZ = [string]$t.hz
    $env:MS_Q = [string]$t.caso
    if ($t.caso) { $id += '-' + $t.caso }
    Write-Host "[$i/$($plan.Count)] $id"
    $env:APPDATA = Join-Path $sesion "perfil-$i"
    New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
    $log = Join-Path $datos "$id.log"
    $salida = Join-Path $sesion "$id.stdout"
    $errores = Join-Path $sesion "$id.stderr"
    $estado = 'INCOMPLETA'
    $codigo = -1
    $ms = ''
    $cierre = $false
    $reloj = [Diagnostics.Stopwatch]::StartNew()
    try {
        $argumentos = @('--headless','--path','.','--fixed-fps',$t.fps,'--quit-after',36000,'--log-file',('"' + $log + '"'),'--script',("res://herramientas/" + $t.ruta + '.gd'))
        $p = Start-Process -FilePath $motor -WorkingDirectory $raiz -ArgumentList $argumentos -PassThru -WindowStyle Hidden -RedirectStandardOutput $salida -RedirectStandardError $errores
        $null = $p.Handle   # 15/12: sin pedir el identificador, PowerShell 5.1 deja ExitCode vacio y todo salia FALLO
        if (!$p.WaitForExit(900000)) {
            $p.Kill()
            $p.WaitForExit()
            $estado = 'TIEMPO_AGOTADO'
        } else {
            $p.WaitForExit()
            $codigo = $p.ExitCode
        }
        $texto = if (Test-Path -LiteralPath $log) { [IO.File]::ReadAllText($log) } else { '' }
        $stderr = [IO.File]::ReadAllText($errores)
        $cierre = $stderr -match 'still in use at exit|leaked at exit|Pages in use exist at exit'
        $fin = [regex]::Matches($texto,'(?m)FALLOS:\s*(\d+)\s*$')
        $erroresMotor = $texto -match '(?m)^(SCRIPT ERROR|ERROR):' -or $stderr -match 'SCRIPT ERROR:'
        if ($estado -ne 'TIEMPO_AGOTADO') {
            if ($erroresMotor) { $estado = 'ERROR_MOTOR' }
            elseif ($fin.Count -gt 0) {
                $n = [int]$fin[$fin.Count-1].Groups[1].Value
                if ($n -eq 0 -and $codigo -eq 0) { $estado = 'OK' }
                elseif ($t.ruta -eq 'prueba_agua_sim' -and $n -eq 1 -and $codigo -eq 1 -and $texto -match '(?m)^FALLO rendimiento \(informativo') { $estado = 'RENDIMIENTO' }
                else { $estado = 'FALLO' }
            }
        }
        if ($estado -eq 'OK' -and $t.ruta -in 'prueba_flotador','prueba_conjuntos_mecanicos') {
            $claves = if ($t.ruta -eq 'prueba_flotador') { 'F01','F02','F03','F04','F05' } else { 'B01','B02','B03','B04','B05','B06','B07','B08' }
            foreach ($clave in $claves) {
                if ($texto -notmatch ("(?m)^OK\s+" + $clave + " ")) { $estado = 'INCOMPLETA' }
            }
        }
        if ($texto -match 'rendimiento \(informativo[^\r\n]*\)\s+([0-9.]+) ms por paso') { $ms = $Matches[1] }
        $marcas = [regex]::Matches($texto,'(?m)^MEDIDA (.+)$')
        foreach ($m in $marcas) {
            $dato = ConvertFrom-Json -InputObject $m.Groups[1].Value
            $medidas += [pscustomobject]@{prueba=$t.ruta; hz=$dato.hz; caso=$dato.caso; valor=$dato.valor; unidad=$dato.unidad; ok=$dato.ok}
        }
        $esperadas = if ($t.caso) {1} elseif ($t.ruta -eq 'fisica_pc2/viento') {12} elseif ($t.ruta -eq 'fisica_pc2/puentes') {16} elseif ($t.ruta -eq 'fisica_pc2/montana') {18} elseif ($t.ruta -eq 'fisica_pc2/fundicion') {24} elseif ($t.ruta -eq 'fisica_pc2/viaducto') {32} elseif ($t.ruta -eq 'fisica_pc2/interacciones') {36} elseif ($t.ruta -eq 'fisica_pc2/valle') {32} elseif ($t.ruta -eq 'fisica_pc2/taller') {40} elseif ($t.ruta -eq 'fisica_pc2/santuario') {40} elseif ($t.ruta -eq 'fisica_pc2/rebobinado') {32} elseif ($t.ruta -eq 'fisica_pc2/molino') {36} elseif ($t.ruta -eq 'fisica_pc2/camaras') {40} else {9}
        if ($t.ruta -like 'fisica_pc2/*' -and $estado -eq 'OK' -and $marcas.Count -ne $esperadas) { $estado = 'INCOMPLETA' }
        if ($t.caso -and $estado -eq 'OK' -and $dato.caso -ne $t.caso) { $estado = 'INCOMPLETA' }
        if (!$texto -and (Test-Path -LiteralPath $salida)) { $texto = [IO.File]::ReadAllText($salida) }
        $texto = $texto + "`r`n--- CONSOLA DE ERROR ---`r`n" + $stderr
        $texto = $texto.Replace($raiz,'<PROYECTO>').Replace($raiz.Replace('\','/'),'<PROYECTO>')
        $texto = $texto.Replace($env:USERPROFILE,'<PERFIL>').Replace($env:USERPROFILE.Replace('\','/'),'<PERFIL>')
        [IO.File]::WriteAllText($log,$texto)
    } catch {
        $estado = 'ERROR_EJECUCION'
        Write-Warning $_.Exception.Message
        $_.Exception.GetType().Name | Set-Content -Path (Join-Path $datos "$id.error.txt")
    }
    $tabla += [pscustomobject]@{prueba=$id; estado=$estado; salida=$codigo; segundos=[math]::Round($reloj.Elapsed.TotalSeconds,1); agua_ms=$ms; aviso_cierre=$cierre}
    $tabla | Export-Csv (Join-Path $datos 'resumen.csv') -NoTypeInformation -Encoding UTF8 -Delimiter ';'
    if ($medidas.Count) { $medidas | Export-Csv (Join-Path $datos 'medidas.csv') -NoTypeInformation -Encoding UTF8 -Delimiter ';' }
    Write-Host "  $estado"
}
$fallos = @($tabla | Where-Object { $_.estado -notin 'OK','RENDIMIENTO' }).Count
$lentas = @($tabla | Where-Object { $_.estado -eq 'RENDIMIENTO' }).Count
$avisos = @($tabla | Where-Object { $_.aviso_cierre }).Count
$informe = @("Magic Symbols / Física PC2 / $nombre","Ejecuciones $i de $($plan.Count)","Incidencias funcionales o de ejecución $fallos","Avisos de rendimiento $lentas","Avisos de cierre $avisos",($tabla | Format-Table -AutoSize | Out-String -Width 180))
$modo = if ($SoloQuimica) {'quimica'} elseif ($SoloViento) {'viento'} elseif ($SoloPuentes) {'puentes'} elseif ($SoloMontana) {'montana'} elseif ($SoloCargas) {'cargas'} elseif ($SoloFundicion) {'fundicion'} elseif ($SoloViaducto) {'viaducto'} elseif ($SoloInteracciones) {'interacciones'} elseif ($SoloValle) {'valle'} elseif ($SoloTaller) {'taller'} elseif ($SoloSantuario) {'santuario'} elseif ($SoloRebobinado) {'rebobinado'} elseif ($SoloMolino) {'molino'} elseif ($SoloCamaras) {'camaras'} else {'completo_camaras'}
Set-Content (Join-Path $datos 'modo.txt') -Value $modo -Encoding ASCII
$informe | Set-Content (Join-Path $datos 'LEER.txt') -Encoding UTF8
foreach ($linea in $informe) { Write-Host $linea }
$zip = Join-Path $destino "$nombre.zip"
Compress-Archive -Path (Join-Path $datos '*') -DestinationPath $zip
Write-Host "Devuelve este archivo: $zip"
if ($fallos) { exit 1 }
exit 0
