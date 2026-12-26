# Fotos de la secuencia del Canouro en el juego, juntas en una hoja. fotos_juego.ps1 -Salida <carpeta> -Segundos "1.2,2.7,…" [-Columnas 3]
param([string]$Salida,[string]$Segundos,[int]$Columnas=3,[int]$Tope=100)
New-Item -ItemType Directory -Force $Salida | Out-Null
$p=Start-Process "$PSScriptRoot\..\..\..\tools\Godot_v4.7.2-stable_win64.exe" -ArgumentList "--path `"$PSScriptRoot\..\..\..`" --resolution 960x540 --script res://herramientas/captura_canouro_cabana.gd -- $($Salida.Replace('\','/')) $Segundos" -PassThru -NoNewWindow -RedirectStandardOutput "$Salida\o.log" -RedirectStandardError "$Salida\e.log"
if(-not $p.WaitForExit($Tope*1000)){ Stop-Process -Id $p.Id; 'tope' }
Get-Content "$Salida\e.log" -Encoding UTF8 | Select-String 'ERROR|Canouro.*WARN|canouro_cab|canouro_act' | Select-Object -First 8 | % Line
$f=@(Get-ChildItem $Salida t_*.jpg | % FullName); & "$PSScriptRoot\hoja.ps1" -Fotos $f -Salida "$Salida\hoja.jpg" -Ancho 640 -Columnas $Columnas -Textos @($f | % { [IO.Path]::GetFileNameWithoutExtension($_) })