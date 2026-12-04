# Rehace TODA la ropa de jugadora_intermedia (2/12): encaja cada prenda en Blender (herramientas/rig/encajar_ropa.py con su ropa_intermedia_*.json),
# la monta como .glb sobre el esqueleto del cuerpo nuevo (herramientas/montar_ropa_glb.gd) y la importa en Godot. El orden importa: cada prenda se
# empuja fuera de las de debajo (`sobre` en su config).
#   powershell -ExecutionPolicy Bypass -File E:\magic-symbols\tools\encajar_ropa_intermedia.ps1 [prenda ...]
# Sin argumentos, todas. Las entradas (los .glb de Meshy normalizados por herramientas/rig/fbx_prenda_a_glb.py) están en
# arte\meshy\entrada\jugadora_intermedia, fuera de git.
$repo = "E:\magic-symbols"
$blender = "C:\Program Files\Blender Foundation\Blender 5.2\blender.exe"
$godot = "$repo\tools\Godot_v4.7.2-stable_win64.exe"
$entrada = "$repo\arte\meshy\entrada\jugadora_intermedia"
$base = "$repo\arte\modelos\jugadora_intermedia.glb"
# 3/12 (espinilla corta y muslos más anchos, herramientas/rig/espinilla_intermedia.py y muslos_intermedia.py): la ropa se encaja sobre el cuerpo SIN
# ensanchar ni acortar, que deja el autorig junto al del juego, y montar_ropa_glb.gd (`muslos`, `espinilla`) la deforma como el cuerpo del juego.
$base_encaje = "$repo\arte\modelos\jugadora_intermedia_encaje.glb"
# prenda (clave de la config y carpeta) , .glb de Meshy normalizado , config , .glb del juego , nombre de la malla
$prendas = @(
	@("conjunto", "conjunto_meshy.glb", "ropa_intermedia_conjunto.json", "ropa_int_conjunto", "Conjunto"),
	@("tunica_verde", "tunica_verde_meshy.glb", "ropa_intermedia_tunica_verde.json", "ropa_int_tunica_verde", "TunicaVerde"),
	@("capucha_verde", "capucha_verde_meshy.glb", "ropa_intermedia_capucha_verde.json", "ropa_int_capucha_verde", "CapuchaVerde"),
	@("capa", "capa_roja_meshy.glb", "ropa_intermedia_capa.json", "ropa_int_capucha", "Capucha"),
	@("tunica_campana", "tunica_campana_meshy.glb", "ropa_intermedia_tunica_campana.json", "ropa_int_tunica_campana", "TunicaCampana"),
	@("capelina_campana", "capelina_campana_meshy.glb", "ropa_intermedia_capelina_campana.json", "ropa_int_capelina_campana", "CapelinaCampana"),
	@("chaleco_rojo", "chaleco_rojo_meshy.glb", "ropa_intermedia_chaleco_rojo.json", "ropa_int_chaleco_rojo", "ChalecoRojo"),
	@("capa_larga", "capa_larga_meshy.glb", "ropa_intermedia_capa_larga.json", "ropa_int_capa_larga", "CapaLarga"),
	# 3/12: la capa roja nueva del uniforme de Sumicio (capucha redonda, esclavina en campana, capa más ancha); va sobre el conjunto y el chaleco.
	@("capa_roja_v2", "capa_roja_v2_meshy.glb", "ropa_intermedia_capa_roja_v2.json", "ropa_int_capa_roja_v2", "CapaRojaV2")
)
Set-Location $repo
# 3/12: montar_ropa_glb.gd carga el cuerpo de la copia importada de Godot (.godot/imported). Si el cuerpo se acaba de regenerar y no se ha importado,
# la prenda sale con el esqueleto VIEJO (pasó con la espinilla corta: capuchas desplazadas y pelo asomando). Se importa antes de empezar.
"== importar el cuerpo en Godot"
$proc = Start-Process -FilePath $godot -ArgumentList @('--headless', '--path', $repo, '--import') -RedirectStandardOutput "$env:TEMP\montar_out.txt" -RedirectStandardError "$env:TEMP\montar_err.txt" -PassThru -Wait
foreach ($p in $prendas) {
	if ($args.Count -gt 0 -and -not ($args -contains $p[0])) { continue }
	"== encajar $($p[0])"
	& $blender -b --factory-startup -P "$repo\herramientas\rig\encajar_ropa.py" -- "$entrada\$($p[1])" $base_encaje "$entrada\ropa\$($p[0])" "$repo\herramientas\rig\$($p[2])" 2>&1 |
		Select-String -Pattern '^(INFORME|EXPORTADA)|Error|Traceback|line \d+' | ForEach-Object { $_.Line.Substring(0, [Math]::Min(200, $_.Line.Length)) }
	# 3/12: la camisa del conjunto se recorta con la silueta del chaleco ya encajado (regla `mapa` de sus zonas). Tras reencajar el chaleco hay que volver a
	# lanzar `conjunto` para que la máscara y el recorte salgan con el chaleco nuevo.
	if ($p[0] -eq 'conjunto' -and (Test-Path "$repo\arte\modelos\ropa_int_chaleco_rojo.glb")) {
		& $blender -b --factory-startup --python "$repo\herramientas\rig\mascara_tapado.py" -- "$repo\arte\modelos\ropa_int_chaleco_rojo.glb" "$repo\herramientas\rig\tapado_chaleco_rojo.png" espinilla 2>&1 |
			Select-String -Pattern '^MASCARA|Error|Traceback' | ForEach-Object { $_.Line }
	}
	"== montar $($p[0])"
	$carpeta = ("$entrada\ropa\$($p[0])").Replace("\", "/")
	$salida = ("$repo\arte\modelos\$($p[3]).glb").Replace("\", "/")
	$argumentos = @('--headless', '--path', $repo, '--script', 'res://herramientas/montar_ropa_glb.gd', '--', $carpeta, $p[0], $salida, $p[4], 'base=res://arte/modelos/jugadora_intermedia.glb', 'muslos', 'espinilla')
	# Si la prenda tiene reglas de zonas (herramientas/rig/zonas_intermedia_<prenda>.json), sale partida en superficies con nombre (Ropa3D apaga las tapadas).
	$zonas = "$repo\herramientas\rig\zonas_intermedia_$($p[0]).json"
	if (Test-Path $zonas) { $argumentos += ("zonas=" + $zonas.Replace("\", "/")) }
	$proc = Start-Process -FilePath $godot -ArgumentList $argumentos -RedirectStandardOutput "$env:TEMP\montar_out.txt" -RedirectStandardError "$env:TEMP\montar_err.txt" -PassThru -Wait
	Get-Content "$env:TEMP\montar_out.txt" -Encoding UTF8 | Where-Object { $_ -match 'EXPORTADO|^ZONA' }
	if ($proc.ExitCode -ne 0) { "FALLO al montar $($p[0])"; exit 1 }
}
# El pelo que sobresale de cada capucha se calcula con las capuchas ya encajadas: se rehace el cuerpo (sus zonas) y se apuntan en ropa.json.
"== zonas de pelo bajo las capuchas"
& $blender -b --factory-startup --python "$repo\tools\autorig_jugadora_intermedia.py" -- "$entrada\decimada\jugadora_intermedia.glb" $base 2>&1 |
	Select-String -Pattern '^zonas|Error|Traceback' | ForEach-Object { $_.Line.Substring(0, [Math]::Min(200, $_.Line.Length)) }
python "$repo\tools\zonas_pelo_intermedia.py"
"== importar en Godot"
$proc = Start-Process -FilePath $godot -ArgumentList @('--headless', '--path', $repo, '--import') -RedirectStandardOutput "$env:TEMP\montar_out.txt" -RedirectStandardError "$env:TEMP\montar_err.txt" -PassThru -Wait
"import: salida $($proc.ExitCode)"
