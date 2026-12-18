# Lanza una o varias pruebas de Godot sin ventana, de una en una, y resume OK / FALLO / errores de script (15/12/2026).
#   powershell -File tools\gd_claude.ps1 prueba_a prueba_b [-Segundos 200] [-Importar] [-Extra "autoprueba"]
param([Parameter(Position = 0, ValueFromRemainingArguments = $true)][string[]]$Pruebas, [int]$Segundos = 200, [switch]$Importar, [string]$Extra = "")
$raiz = Split-Path -Parent $PSScriptRoot
$godot = Join-Path $raiz "tools\Godot_v4.7.2-stable_win64.exe"
$sal = Join-Path $raiz "output\gd_claude"
New-Item -ItemType Directory -Force $sal | Out-Null
if ($Importar) {
    $p = Start-Process -FilePath $godot -WorkingDirectory $raiz -ArgumentList '--headless', '--path', '.', '--import' -RedirectStandardOutput "$sal\_import.txt" -RedirectStandardError "$sal\_import_err.txt" -PassThru -NoNewWindow
    if (-not $p.WaitForExit(300000)) { $p.Kill() }
}
foreach ($n in $Pruebas) {
    $a = @('--headless', '--fixed-fps', '30', '--path', '.', '--script', "res://herramientas/$n.gd")
    if ($Extra) { $a += '--'; $a += $Extra.Split(' ') }
    $p = Start-Process -FilePath $godot -WorkingDirectory $raiz -ArgumentList $a -RedirectStandardOutput "$sal\$n.txt" -RedirectStandardError "$sal\${n}_err.txt" -PassThru -NoNewWindow
    $fin = $p.WaitForExit($Segundos * 1000)
    if (-not $fin) { $p.Kill() }
    $ok = (Select-String -Path "$sal\$n.txt" -Pattern '^\s*OK\b' -Encoding UTF8).Count
    $fa = (Select-String -Path "$sal\$n.txt" -Pattern '^\s*FALLO[ :]' -Encoding UTF8).Count
    $er = (Select-String -Path "$sal\$n.txt", "$sal\${n}_err.txt" -Pattern 'SCRIPT ERROR|Parse Error' -Encoding UTF8).Count
    $cierre = (Select-String -Path "$sal\$n.txt" -Pattern '^FALLOS: ' -Encoding UTF8 | Select-Object -Last 1).Line
    "$n  terminó=$fin ok=$ok fallos=$fa errores=$er  [$cierre]"
    Select-String -Path "$sal\$n.txt", "$sal\${n}_err.txt" -Pattern '^\s*FALLO[ :]|SCRIPT ERROR|Parse Error|^\s+at: |^\s+\[[0-2]\] ' -Encoding UTF8 | Select-Object -First 12 | ForEach-Object { "   " + $_.Line.Substring(0, [Math]::Min(300, $_.Line.Length)) }
}
