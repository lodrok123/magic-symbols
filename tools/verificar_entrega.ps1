#requires -Version 5.1
# 26/12/2026 (Fase 9) - Comprueba en OTRO ordenador un .zip de la demo hecho con preparar_demo --zip. No necesita Godot ni Python.
#   powershell -ExecutionPolicy Bypass -File verificar_entrega.ps1 -Zip MagicSymbols_demo_X.zip            suma, contenido y extraccion en una carpeta nueva
#   powershell -ExecutionPolicy Bypass -File verificar_entrega.ps1 -Zip MagicSymbols_demo_X.zip -Abrir     ademas abre el juego 60 s con un perfil vacio y mira si da errores
# El .zip.sha256 tiene que estar al lado del .zip.
param(
    [Parameter(Mandatory=$true)][string]$Zip,
    [switch]$Abrir,
    [ValidateRange(10,600)][int]$Segundos=60
)
$ErrorActionPreference='Stop'
Add-Type -AssemblyName System.IO.Compression.FileSystem
$ruta=(Get-Item -LiteralPath $Zip).FullName
$suma=(Get-Content -LiteralPath ($ruta+'.sha256') -Raw).Trim().Split(' ')[0]
if ((Get-FileHash -LiteralPath $ruta -Algorithm SHA256).Hash -ne $suma) { throw 'El .zip no es igual que el original: la suma no coincide.' }
$raiz=Join-Path $env:TEMP ('MagicSymbols_'+[guid]::NewGuid().ToString('N'))
$carpeta=Join-Path $raiz 'demo'
$perfil=Join-Path $raiz 'perfil'
$null=New-Item -Path $carpeta,$perfil -ItemType Directory -Force
$arch=[IO.Compression.ZipFile]::OpenRead($ruta)
try {
    foreach ($e in $arch.Entries) {
        if ($e.FullName -match '[\\/:]') { throw "Nombre inesperado en el .zip: $($e.FullName)" }
        [IO.Compression.ZipFileExtensions]::ExtractToFile($e,(Join-Path $carpeta $e.FullName),$false)
    }
} finally { $arch.Dispose() }
$man=Get-Content -LiteralPath (Join-Path $carpeta 'manifiesto.json') -Raw -Encoding UTF8 | ConvertFrom-Json
$lista=@($man.archivos.PSObject.Properties)
foreach ($p in $lista) {
    $f=Join-Path $carpeta $p.Name
    if (-not (Test-Path -LiteralPath $f)) { throw "Falta $($p.Name)" }
    if ((Get-FileHash -LiteralPath $f -Algorithm SHA256).Hash -ne $p.Value.sha256) { throw "$($p.Name) no es igual que el original" }
}
$sobra=@(Get-ChildItem -LiteralPath $carpeta | Where-Object { $_.Name -ne 'manifiesto.json' -and $lista.Name -notcontains $_.Name })
if ($sobra) { throw "Archivos que no estan en el manifiesto: $($sobra.Name -join ', ')" }
Write-Output "BIEN  $($lista.Count) archivos iguales que el original (commit $($man.commit)). Extraido en $raiz"
if (-not $Abrir) { return }
$err=Join-Path $raiz 'errores.log'
$antes=$env:APPDATA
$env:APPDATA=$perfil
try { $j=Start-Process -FilePath (Join-Path $carpeta 'MagicSymbols.exe') -WorkingDirectory $carpeta -ArgumentList '--windowed','--resolution','1280x720' -RedirectStandardError $err -PassThru } finally { $env:APPDATA=$antes }
if ($j.WaitForExit($Segundos*1000)) { throw "El juego se cerro solo. Mira $err" }
$malos=@(Get-Content -LiteralPath $err -Encoding UTF8 | Select-String 'ERROR')
$null=$j.CloseMainWindow()
if (-not $j.WaitForExit(10000)) { Write-Warning 'La ventana sigue abierta: cierrala a mano.' }
if ($malos.Count) { throw "El juego da $($malos.Count) errores. El primero: $($malos[0])" }
Write-Output "BIEN  El juego ha estado $Segundos s abierto sin errores. Mira tu que el menu se vea bien."
