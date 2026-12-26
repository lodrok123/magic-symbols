# Hace piezas del Bosque 03 repartidas en varios Blender a la vez.  .\herramientas\blender\bosque03\lanzar.ps1 -Piezas a,b,c -Salida <carpeta> [-Tope 150]
param([string[]]$Piezas, [string]$Salida, [int]$Tope = 110, [int]$Grupos = 4)
$b = 'C:\Program Files\Blender Foundation\Blender 5.2\blender.exe'
New-Item -ItemType Directory -Force $Salida | Out-Null
$ps = @()
for ($g = 0; $g -lt [Math]::Min($Grupos, $Piezas.Count); $g++) {
  $mias = @(for ($i = $g; $i -lt $Piezas.Count; $i += $Grupos) { $Piezas[$i] }) -join ','
  $ps += Start-Process $b -ArgumentList "--background --factory-startup --python `"$PSScriptRoot\hacer.py`" -- `"$Salida\glb`" `"$Salida\fotos`" $mias" -PassThru -WindowStyle Hidden -RedirectStandardOutput "$Salida\log$g.txt" -RedirectStandardError "$Salida\log$g.err"
}
$t = Get-Date
while (((Get-Date) - $t).TotalSeconds -lt $Tope -and ($ps | Where-Object { -not $_.HasExited })) { Start-Sleep -Milliseconds 700 }
foreach ($p in $ps) { if (-not $p.HasExited) { Stop-Process -Id $p.Id; "CORTADO $($p.Id)" } }
for ($g = 0; $g -lt $ps.Count; $g++) { Get-Content "$Salida\log$g.txt" | Select-String 'PIEZA'; Get-Content "$Salida\log$g.err" | Select-String 'Error|line \d+' }
"{0:N0} s" -f ((Get-Date) - $t).TotalSeconds