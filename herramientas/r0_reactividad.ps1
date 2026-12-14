param([ValidateRange(1,5)][int]$Opcion = 4)
$ErrorActionPreference = 'Stop'
$raiz = Split-Path $PSScriptRoot -Parent
$motor = Join-Path $raiz 'tools\Godot_v4.7.2-stable_win64.exe'
$carpeta = Join-Path $raiz ('output\r0\' + (Get-Date -Format 'yyyyMMdd-HHmmss-fff') + "-$PID")
$antes = @{}
foreach ($clave in 'APPDATA','MAGIC_R0','R0_LIBRE','R0_PILOTO','R0_HIELO','R0_FOTOS','R0_RELOJ','R1_COBERTURA') {
    $antes[$clave] = [Environment]::GetEnvironmentVariable($clave)
}
try {
    New-Item -ItemType Directory -Path $carpeta | Out-Null
    New-Item -ItemType File -Path (Join-Path $carpeta '.gdignore') | Out-Null
    $env:MAGIC_R0 = $carpeta
    $env:R0_LIBRE = [int]($Opcion -le 3)
    $env:R0_FOTOS = [int]($Opcion -eq 5)
    $env:R0_RELOJ = [int]($Opcion -eq 4)
    $env:R0_HIELO = [int]($Opcion -eq 3)
    $env:R1_COBERTURA = [int]($Opcion -eq 1)
    $env:R0_PILOTO = if ($Opcion -eq 1) {'cuenco'} elseif ($Opcion -le 3) {'telarana'} else {'ambos'}
    $casos = @('escenario_r0')
    if ($Opcion -eq 4) {
        $casos += 'prueba_materia_reactivos_2','prueba_materia_reactivos_3','prueba_reacciones_entorno_objetos','prueba_cobertura_vapor'
    }
    Write-Host "Resultados en $carpeta"
    $fallos = 0
    foreach ($caso in $casos) {
        $env:APPDATA = Join-Path $carpeta $caso
        New-Item -ItemType Directory -Path $env:APPDATA | Out-Null
        $log = Join-Path $carpeta "$caso.log"
        $opciones = if ($Opcion -eq 4) {'--headless'} elseif ($Opcion -eq 5) {'--resolution 960x540 --audio-driver Dummy'} else {'--resolution 1280x720'}
        if ($Opcion -ge 4) { $opciones += ' --fixed-fps 30 --quit-after 5400' }
        $ventana = if ($Opcion -eq 4) {'Hidden'} else {'Normal'}
        Write-Host "Abriendo $caso..."
        $argumentos = "$opciones --path . --script res://herramientas/$caso.gd --log-file " + '"' + $log + '"'
        $proceso = Start-Process -FilePath $motor -WorkingDirectory $raiz -ArgumentList $argumentos -PassThru -Wait -WindowStyle $ventana
        $lineas = Get-Content -LiteralPath $log -Encoding UTF8
        $errores = @($lineas -match '^SCRIPT ERROR|^FALLO |^ERROR:')
        $errores | Select-Object -First 12 | ForEach-Object { Write-Host $_ }
        if ($caso -eq 'prueba_materia_reactivos_2') {
            $lineas -match '^R0_MATRIZ ' -replace '^R0_MATRIZ ','' | Set-Content -Encoding UTF8 -Path (Join-Path $carpeta 'matriz.jsonl')
        }
        $completo = if ($Opcion -le 3) {
            $lineas -match '"paso":"libre"'
        } else {
            $lineas -match '^FALLOS: 0\s*$'
        }
        if (!$completo -or $proceso.ExitCode -ne 0 -or $errores.Count) {
            Write-Host "REVISAR $log"
            $fallos++
        } else {
            Write-Host "OK $caso"
        }
    }
    if ($fallos) { throw "$fallos ejecuciones requieren revision. Consulta $carpeta" }
} finally {
    foreach ($clave in $antes.Keys) {
        [Environment]::SetEnvironmentVariable($clave, $antes[$clave], 'Process')
    }
}
