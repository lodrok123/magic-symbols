# 26/12/2026 - Monta el gif de revision del haz de gas con los fotogramas de herramientas/captura_gif_haz_gas.gd.
# (Sin acentos a proposito: PowerShell 5.1 lee los .ps1 sin BOM en ANSI.)
#   powershell -File tools\gif_haz_gas.ps1 -Carpeta output\haz_gas_gif -Elemento agua -Antes antes -Despues prop -Salida docs\capturas\...\agua.gif
# Arriba la etiqueta -Antes, abajo -Despues; a la izquierda el haz basico, a la derecha el maximo. En este portatil no hay PIL, cv2 ni ffmpeg:
# compone con System.Drawing, codifica con WPF (GifBitmapEncoder) y herramientas/gif_tiempos.py pone el ritmo y el bucle.
param(
	[string]$Carpeta = "output\haz_gas_gif",
	[string]$Elemento = "agua",
	[string]$Antes = "antes",
	[string]$Despues = "prop",
	[string]$RotuloAntes = "AHORA",
	[string]$RotuloDespues = "PROPUESTA",
	[string]$Salida = "output\haz_gas_gif\revision.gif",
	[int]$Centesimas = 6,
	[int]$CeldaAncho = 340,
	[int]$CeldaAlto = 212
)
Add-Type -AssemblyName System.Drawing
Add-Type -AssemblyName PresentationCore
Add-Type -AssemblyName WindowsBase
$raiz = Split-Path -Parent $PSScriptRoot
$dir = Join-Path $raiz $Carpeta
$sal = Join-Path $raiz $Salida
New-Item -ItemType Directory -Force (Split-Path -Parent $sal) | Out-Null
$cw = $CeldaAncho; $ch = $CeldaAlto; $sep = 4
$ancho = 2 * $cw + $sep; $alto = 2 * $ch + $sep
$filas = @(@($Antes, $RotuloAntes), @($Despues, $RotuloDespues))
$cols = @(@("basico", "basico"), @("max", "maximo"))
$n = (Get-ChildItem $dir -Filter "$($Antes)_$($Elemento)_basico_*.png").Count
$fuente = New-Object System.Drawing.Font "Segoe UI", 10, ([System.Drawing.FontStyle]::Bold)
$negro = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(190, 0, 0, 0))
$enc = New-Object System.Windows.Media.Imaging.GifBitmapEncoder
for ($i = 0; $i -lt $n; $i++) {
	$bmp = New-Object System.Drawing.Bitmap $ancho, $alto
	$bmp.SetResolution(96, 96)
	$gr = [System.Drawing.Graphics]::FromImage($bmp)
	$gr.TextRenderingHint = "AntiAlias"
	$gr.Clear([System.Drawing.Color]::FromArgb(26, 27, 32))
	for ($r = 0; $r -lt 2; $r++) {
		for ($c = 0; $c -lt 2; $c++) {
			$f = Join-Path $dir ("{0}_{1}_{2}_{3:00}.png" -f $filas[$r][0], $Elemento, $cols[$c][0], $i)
			if (-not (Test-Path $f)) { continue }
			$img = [System.Drawing.Image]::FromFile($f)
			$x = $c * ($cw + $sep); $y = $r * ($ch + $sep)
			$rc = New-Object System.Drawing.Rectangle ([int]$x), ([int]$y), ([int]$cw), ([int]$ch)
			$gr.DrawImage($img, $rc)
			$img.Dispose()
			$tx = "$($filas[$r][1]) - $($cols[$c][1])"
			$sz = $gr.MeasureString($tx, $fuente)
			$gr.FillRectangle($negro, [single]($x + 5), [single]($y + 5), [single]($sz.Width + 6), [single]($sz.Height + 2))
			$gr.DrawString($tx, $fuente, [System.Drawing.Brushes]::White, [single]($x + 8), [single]($y + 6))
		}
	}
	$gr.Dispose()
	$ms = New-Object System.IO.MemoryStream
	$bmp.Save($ms, [System.Drawing.Imaging.ImageFormat]::Png)
	$bmp.Dispose()
	$ms.Position = 0
	$dec = New-Object System.Windows.Media.Imaging.PngBitmapDecoder $ms, ([System.Windows.Media.Imaging.BitmapCreateOptions]::PreservePixelFormat), ([System.Windows.Media.Imaging.BitmapCacheOption]::OnLoad)
	$enc.Frames.Add($dec.Frames[0])
	$ms.Dispose()
}
$crudo = "$sal.crudo"
$fs = [System.IO.File]::Create($crudo)
$enc.Save($fs)
$fs.Close()
python (Join-Path $raiz "herramientas\gif_tiempos.py") $crudo $sal $Centesimas
Remove-Item $crudo
Get-Item $sal | Select-Object Name, Length
