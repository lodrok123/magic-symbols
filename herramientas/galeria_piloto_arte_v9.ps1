# Genera la comparación visual y verifica cámaras, PNG y control de color del agua.
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$arteWorkspace = (Resolve-Path (Join-Path $PSScriptRoot '..')).Path
$arteDir = Join-Path $arteWorkspace 'output\piloto_arte_v9'
$arteV8 = Get-Content -LiteralPath (Join-Path $arteDir 'v8.json') -Raw | ConvertFrom-Json
$arteV9 = Get-Content -LiteralPath (Join-Path $arteDir 'v9.json') -Raw | ConvertFrom-Json
if ($arteV8.fallos -ne 0 -or $arteV9.fallos -ne 0) { throw 'Hay fallos en las capturas: revisar los registros.' }
$arteFont = New-Object System.Drawing.Font('Segoe UI',16)
$arteWhite = [System.Drawing.Brushes]::White
$arteChecks = @()
$arteSections = @()
$arteTitles = @('Entrada','Paso entre masas de bosque','Pradera de la ribera','Puente','Orilla norte','Escalera','Santuario','Castro','Roble','Mirador')
$arteSheet = New-Object System.Drawing.Bitmap(1600, (10 * 482))
$arteSG = [System.Drawing.Graphics]::FromImage($arteSheet)
$arteSG.Clear([System.Drawing.Color]::FromArgb(24,28,25))
$arteSG.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
for ($i=0; $i -lt $arteV8.fotos.Count; $i++) {
    $a = $arteV8.fotos[$i]
    $b = $arteV9.fotos[$i]
    if (($a.transformacion | ConvertTo-Json -Compress) -ne ($b.transformacion | ConvertTo-Json -Compress) -or $a.fov -ne $b.fov) { throw ('Cámara distinta: ' + $a.archivo) }
    $im8 = [System.Drawing.Image]::FromFile((Join-Path $arteDir $a.archivo))
    $im9 = [System.Drawing.Image]::FromFile((Join-Path $arteDir $b.archivo))
    if ($im8.Width -ne 1600 -or $im8.Height -ne 900 -or $im9.Size -ne $im8.Size) { throw 'Dimensiones incorrectas.' }
    $bmp = New-Object System.Drawing.Bitmap(1600,482)
    $g = [System.Drawing.Graphics]::FromImage($bmp)
    $g.Clear([System.Drawing.Color]::FromArgb(24,28,25))
    $g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $g.DrawString(('V8 | ' + $arteTitles[$i]),$arteFont,$arteWhite,8,2)
    $g.DrawString(('V9 | ' + $arteTitles[$i]),$arteFont,$arteWhite,808,2)
    $g.DrawImage($im8,0,32,800,450)
    $g.DrawImage($im9,800,32,800,450)
    $stem = $a.archivo.Replace('_v8.png','')
    $bmp.Save((Join-Path $arteDir ($stem + '_comparacion.jpg')),[System.Drawing.Imaging.ImageFormat]::Jpeg)
    $arteSG.DrawImage($bmp,0,($i * 482),1600,482)
    $g.Dispose(); $bmp.Dispose(); $im8.Dispose(); $im9.Dispose()
    $arteChecks += @{ vista=$stem; camara_igual=$true; resolucion=@(1600,900) }
    $arteSections += @"
<section id="$stem"><h2>$($arteTitles[$i])</h2>
<div class="compare" style="--pos:50%"><img loading="lazy" src="../output/piloto_arte_v9/$($a.archivo)" alt="V8: $($arteTitles[$i])">
<div class="after"><img loading="lazy" src="../output/piloto_arte_v9/$($b.archivo)" alt="V9: $($arteTitles[$i])"></div>
<span class="tag left">V8</span><span class="tag right">V9</span><input aria-label="Comparar V8 y V9 en $($arteTitles[$i])" type="range" min="0" max="100" value="50"></div>
<p class="links"><a href="../output/piloto_arte_v9/$($a.archivo)">Original V8</a> · <a href="../output/piloto_arte_v9/$($b.archivo)">Original V9</a> · <a href="../output/piloto_arte_v9/${stem}_comparacion.jpg">Lado a lado</a></p></section>
"@
}
$arteSheet.Save((Join-Path $arteDir 'contacto_v8_v9.jpg'),[System.Drawing.Imaging.ImageFormat]::Jpeg)
$arteSG.Dispose(); $arteSheet.Dispose(); $arteFont.Dispose()
$arteWA = New-Object System.Drawing.Bitmap((Join-Path $arteDir '04_puente_v8.png'))
$arteWB = New-Object System.Drawing.Bitmap((Join-Path $arteDir '04_puente_v9.png'))
[double]$arteN = 0
$arteAbs = @(0.0,0.0,0.0)
$arteSigned = @(0.0,0.0,0.0)
for ($y=240; $y -lt 470; $y+=2) {
    for ($x=0; $x -lt 1600; $x+=2) {
        $ca = $arteWA.GetPixel($x,$y)
        $cb = $arteWB.GetPixel($x,$y)
        if ($ca.B -gt $ca.R*1.3 -and $ca.B -gt 120 -and $ca.G -gt $ca.R*1.1 -and $cb.B -gt $cb.R*1.3 -and $cb.B -gt 120 -and $cb.G -gt $cb.R*1.1) {
            $arteN++
            $arteSigned[0] += [int]$cb.R - [int]$ca.R
            $arteSigned[1] += [int]$cb.G - [int]$ca.G
            $arteSigned[2] += [int]$cb.B - [int]$ca.B
            $arteAbs[0] += [Math]::Abs([int]$cb.R - [int]$ca.R)
            $arteAbs[1] += [Math]::Abs([int]$cb.G - [int]$ca.G)
            $arteAbs[2] += [Math]::Abs([int]$cb.B - [int]$ca.B)
        }
    }
}
$arteWA.Dispose(); $arteWB.Dispose()
$arteWater = @($arteN)
foreach ($v in ($arteAbs + $arteSigned)) { $arteWater += $v / [Math]::Max($arteN,1) }
$arteWaterOk = $arteWater[0] -gt 2000 -and $arteWater[1] -lt 8 -and $arteWater[2] -lt 8 -and $arteWater[3] -lt 8
$arteResult = @{ vistas=$arteChecks; agua=@{pixeles=$arteWater[0]; mae_rgb=@($arteWater[1],$arteWater[2],$arteWater[3]); diferencia_media_rgb=@($arteWater[4],$arteWater[5],$arteWater[6]); umbral=8; correcto=$arteWaterOk; region=@(0,240,1600,470); nota='Píxeles azules comunes, imágenes de cámara idéntica y reloj de shader fijo. No verifica la dinámica del agua.'} }
$arteResult | ConvertTo-Json -Depth 10 | Set-Content -LiteralPath (Join-Path $arteDir 'verificacion.json') -Encoding utf8
$arteRgbText = '{0:N2} · {1:N2} · {2:N2}' -f $arteWater[1],$arteWater[2],$arteWater[3]
$arteBody = $arteSections -join "`n"
$arteHtml = @"
<!doctype html><html lang="es"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"><title>Prueba V9 frente a V8 · Magic Symbols</title>
<style>
:root{color-scheme:dark}*{box-sizing:border-box}body{margin:0;background:#171d1a;color:#e5e9df;font:17px/1.6 system-ui,sans-serif}main{max-width:1280px;margin:auto;padding:32px 22px 80px}h1{font-size:clamp(28px,4vw,44px);line-height:1.15}h2{font-size:24px;color:#dfc795;margin-top:40px}a{color:#abd5bf}.sub,.links{font-size:14px;color:#aab8ad}p,li{max-width:1080px}.lead{font-size:21px;border-left:3px solid #dfc795;padding-left:20px}.box{padding:18px 22px;background:#232d26;border-radius:8px}.compare{position:relative;overflow:hidden;border-radius:6px;--pos:50%}.compare img{display:block;width:100%;height:auto}.after{position:absolute;inset:0;clip-path:inset(0 0 0 var(--pos))}.after img{width:100%;height:100%}.compare::after{content:'';position:absolute;left:var(--pos);top:0;bottom:0;width:2px;background:#fff;pointer-events:none}.tag{position:absolute;top:10px;padding:3px 12px;border-radius:4px;background:#171d1ade;pointer-events:none}.left{left:10px}.right{right:10px}input[type=range]{position:absolute;inset:0;width:100%;height:100%;opacity:0;cursor:ew-resize;margin:0}button{background:#324c3c;color:#fff;border:1px solid #6c8674;padding:8px 18px;border-radius:6px;cursor:pointer;margin:4px}nav{position:sticky;top:0;z-index:5;background:#171d1aeb;padding:8px 0;backdrop-filter:blur(8px)}.hero{width:100%;height:auto;border-radius:6px}table{border-collapse:collapse;font-size:15px;width:100%}td,th{border-bottom:1px solid #405044;padding:12px;text-align:left;vertical-align:top}
</style></head><body><main><p class="sub">Magic Symbols · 6 diciembre 2026 · prueba independiente sobre el mapa V8</p>
<h1>V9 frente a V8: follaje, hierba y encuentro con la ribera.</h1>
<p class="lead">La V9 sustituye los arbustos redondos por grupos de hojas con seis portes, curva las briznas decorativas y trabaja el margen terrestre del tramo entrada–paso–puente. El mapa, las colisiones y la luz se comparan contra la V8 actual.</p>
<p><b>Para jugar:</b> <a href="../tools/probar_piloto_arte_v9.cmd">abrir prueba V9</a>. La V8 sigue disponible con <code>tools\probar_piloto_arte.cmd v8</code>. Ctrl+1…7 visita los rincones; Ins cambia de cámara. Ctrl+F1 muestra la base sin vestir, no la V8.</p>
<img class="hero" src="../output/piloto_arte_v9/02_paso_comparacion.jpg" alt="Comparación lado a lado: V8 izquierda, V9 derecha">
<h2>Qué se está probando</h2><table><tr><th>Elemento</th><th>V8</th><th>Prueba V9</th></tr>
<tr><td>Arbustos</td><td>Copas de volúmenes redondos y moteado fino.</td><td>Mallas propias de hojas anchas, seis variantes, color mate y variación amplia. Se mantienen los pies, giros y escalas uniformes de V8. La disolución actúa sobre hojas que tapan el pecho, sin desvanecer todo el arbusto por cercanía a cámara.</td></tr>
<tr><td>Hierba decorativa</td><td>Tres triángulos por brizna y punta larga.</td><td>Brizna curvada de ocho triángulos, punta corta y paleta menos amarilla. Misma semilla, densidad 56 frente a 40 y altura algo reducida en el tramo de prueba. Se conservan viento, contacto, pisado y estados del sistema existente.</td></tr>
<tr><td>Suelo y ribera</td><td>Banda terrestre bastante continua y gris.</td><td>Humus y musgo bajo los grupos del tramo, variación de limo y vegetación en la parte seca, y 35 piezas adicionales de roca/helecho fuera de puzles y del eje del puente. La mezcla de suelo se excluye a ras y por debajo del agua.</td></tr>
</table>
<h2>Lectura de la comparación</h2><div id="lectura">
<p><b>La mejora más clara es la forma de la hierba:</b> las puntas dejan de parecer esquirlas y las manchas se leen más bajas y curvas. La densidad adicional compensa parte del suelo que dejaba descubierto la primera prueba, pero aún se ve más suelo que en V8: conviene recuperar cobertura baja en grupos antes de dar el césped por cerrado. La hierba alta funcional del mapa conserva su sistema.</p>
<p><b>El matorral gana un acabado más tranquilo y pierde el moteado duro de V8.</b> Las hojas pequeñas rompen el borde, pero siguen apareciendo masas redondas a intervalos parecidos y en sombra falta variedad de valor y detalle. Esta sustitución por sí sola todavía no alcanza la riqueza de Tiny Glade: el paso siguiente sería recomponer los grupos, con roca, raíces y diferencias de altura, en lugar de conservar todas las posiciones de V8.</p>
<p><b>La ribera mejora de forma moderada.</b> El suelo seco y los grupos añadidos integran mejor el margen, pero la franja gris y el canal recto continúan visibles. El puente y la escalera conservan una lectura clara; el santuario conserva el caso pendiente de la columna que tapa a la protagonista. La prueba no cambia esos elementos.</p>
<p>Conservaría la dirección de la hierba y el color más sereno del follaje. Refinaría la composición y el volumen de los arbustos antes de trasladarlos al generador. La V8 permanece disponible para contrastar estas decisiones durante el recorrido.</p></div>
<h2>Controles de la prueba</h2><div class="box"><p>Diez parejas nuevas a 1600 × 900. V9 utiliza las diez matrices de cámara guardadas por V8, con FOV 55°. Reloj de shader fijado a 4 s; sin precalentado, combate, HUD ni partículas ambientales, en ambas versiones.</p>
<p>Los manifiestos comparan mapa, casillas bloqueadas, número de cuerpos sólidos, relieve bajo, rampas, sol y materiales del agua. Control de color del agua en el puente: error absoluto medio RGB <b>[$arteRgbText] / 255</b>, sobre $($arteWater[0]) píxeles azules comunes. Resultado del control: <b>$arteWaterOk</b>.</p>
<p>Se conservan los volúmenes originales de los arbustos únicamente como proyectores de sombra sobre el agua y las hojas nuevas proyectan sombra solo sobre tierra: permite aislar su aspecto y mantener la iluminación del agua. Es una solución de ensayo que conserva geometría adicional. La hierba también añade geometría (8 frente a 3 triángulos por brizna y mayor densidad). Falta medir el coste real de GPU y hacer un recorrido manual; estas capturas no certifican rendimiento ni jugabilidad. Persisten los avisos previos de siete piezas sin resolver y los avisos de liberación de recursos al salir del motor.</p>
<p><a href="../output/piloto_arte_v9/v8.json">Manifiesto V8</a> · <a href="../output/piloto_arte_v9/v9.json">Manifiesto V9</a> · <a href="../output/piloto_arte_v9/verificacion.json">Verificación de cámaras y agua</a> · <a href="../output/piloto_arte_v9/contacto_v8_v9.jpg">Lámina completa</a> · <a href="REVISION_ARTE_V8_2026-12-05.html">Diagnóstico previo</a></p></div>
<nav><b>Comparar:</b> <button data-pos="100">Todo V8</button><button data-pos="50">Mitad y mitad</button><button data-pos="0">Todo V9</button><span class="sub">Arrastra cada imagen para mover la cortinilla.</span></nav>
$arteBody
</main><script>document.querySelectorAll('input[type=range]').forEach(x=>x.addEventListener('input',()=>x.closest('.compare').style.setProperty('--pos',x.value+'%')));document.querySelectorAll('button[data-pos]').forEach(b=>b.addEventListener('click',()=>document.querySelectorAll('.compare').forEach(c=>{c.style.setProperty('--pos',b.dataset.pos+'%');c.querySelector('input').value=b.dataset.pos})));</script></body></html>
"@
$arteHtml | Set-Content -LiteralPath (Join-Path $arteWorkspace 'docs\PILOTO_ARTE_V9_2026-12-06.html') -Encoding utf8
'Diez parejas y cámaras verificadas. MAE RGB del agua: [' + $arteRgbText + ']. Control correcto: ' + $arteWaterOk
if (-not $arteWaterOk) { throw 'El control visual del agua supera el umbral; revisar antes de entregar.' }


