# Junta láminas 16:9 con rótulo. hoja.ps1 -Fotos a,b -Salida s.jpg -Columnas 2 -Ancho 760 [-Textos "1 · …","2 · …"]
param([string[]]$Fotos,[string]$Salida,[int]$Columnas=2,[int]$Ancho=760,[string[]]$Textos=@(),[string]$Titulo='')
Add-Type -AssemblyName System.Drawing
$h=[int]($Ancho*9/16); $p=if($Textos){64}else{0}; $c=if($Titulo){70}else{0}; $f=[Math]::Ceiling($Fotos.Count/$Columnas)
$b=New-Object Drawing.Bitmap ($Ancho*$Columnas+10*($Columnas+1)),($c+($h+$p+10)*$f+10); $g=[Drawing.Graphics]::FromImage($b); $g.InterpolationMode='HighQualityBicubic'; $g.TextRenderingHint='AntiAlias'; $g.Clear([Drawing.Color]::FromArgb(14,16,22))
$l=New-Object Drawing.Font 'Georgia',14; $cl=New-Object Drawing.SolidBrush ([Drawing.Color]::FromArgb(236,214,173))
if($Titulo){ $g.DrawString($Titulo,(New-Object Drawing.Font 'Georgia',26),$cl,14,14) }
for($i=0;$i -lt $Fotos.Count;$i++){ $x=10+($i%$Columnas)*($Ancho+10); $y=$c+10+[Math]::Floor($i/$Columnas)*($h+$p+10); $im=[Drawing.Image]::FromFile($Fotos[$i]); $g.DrawImage($im,$x,$y,$Ancho,$h); $im.Dispose(); if($Textos){ $g.DrawString($Textos[$i],$l,$cl,(New-Object Drawing.RectangleF $x,($y+$h+6),$Ancho,($p-6))) } }
$b.Save($Salida,[Drawing.Imaging.ImageFormat]::Jpeg); $g.Dispose(); $b.Dispose()