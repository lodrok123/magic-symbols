# Junta fotos en una hoja: .\hoja.ps1 -Fotos a.jpg,b.jpg -Salida hoja.jpg [-Columnas 4] [-Lado 480]
param([string[]]$Fotos,[string]$Salida,[int]$Columnas=4,[int]$Lado=480)
Add-Type -AssemblyName System.Drawing
$f=[Math]::Ceiling($Fotos.Count/$Columnas); $b=New-Object Drawing.Bitmap ($Lado*[Math]::Min($Columnas,$Fotos.Count)),($Lado*$f); $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'
$fu=New-Object Drawing.Font 'Segoe UI',11
for($i=0;$i -lt $Fotos.Count;$i++){ $im=[Drawing.Image]::FromFile($Fotos[$i]); $x=($i%$Columnas)*$Lado; $y=[Math]::Floor($i/$Columnas)*$Lado; $g.DrawImage($im,$x,$y,$Lado,$Lado); $g.DrawString([IO.Path]::GetFileNameWithoutExtension($Fotos[$i]),$fu,[Drawing.Brushes]::White,$x+6,$y+4); $im.Dispose() }
$b.Save($Salida,[Drawing.Imaging.ImageFormat]::Jpeg); $g.Dispose(); $b.Dispose()