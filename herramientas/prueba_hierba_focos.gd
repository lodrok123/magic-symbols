extends "res://herramientas/escenario_base.gd"
## PRUEBA DE LA HIERBA EN FOCOS (31/12/2026, Pablo: «que en la generación de niveles no se distribuya la hierba en todo el nivel, desperdigada, sino por pequeños focos»):
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_hierba_focos.gd
##   1. el generador: con `hierba_focos` escribe UNA línea `; focos_hierba x,y,r …`; con 0 no la escribe; el resto del mapa es idéntico; misma semilla = mismos focos; más densidad = más focos;
##      los mapas nuevos lo llevan encendido y los parámetros por defecto (los de los mapas ya hechos) no; los focos caen en suelo libre y no pegados al borde sur;
##   2. la maqueta (`Bosque01Prototipo01`): lee la línea; dentro de los focos hay hierba y a más de 2,5 casillas de todos no hay (`_mata_hierba` = 0), y ocupan poco del suelo. (Un nivel sin la línea sigue como siempre: `prueba_hierba_matas`.)

const Gen = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const Exp = preload("res://herramientas/generador_mapas/exportador_mapa.gd")
const RUTA_MAPA: String = "res://mundo/datos_nivel/mapas/Bosque01Prototipo01.txt"
const MARCA: String = "; focos_hierba"


func _escenario() -> void:
	Flags.nuevo()
	Estado.nuevo()
	_generador()
	await cargar("res://escenas/PruebaBosque01Prototipo01.tscn", false, 900)
	_maqueta_con_focos()


func _mapa(focos: float, semilla: int = 7) -> Dictionary:
	var p: Dictionary = Gen.parametros_defecto()
	p.merge(Gen.extras_mapa_nuevo(), true)
	p["estilo"] = "bosque"
	p["semilla"] = semilla
	p["hierba_focos"] = focos
	return Gen.new().generar(p)


func _lineas(m: Dictionary, con: bool) -> Array:
	return Array(m["lineas"]).filter(func(l: Variant) -> bool: return String(l).begins_with(MARCA) == con)


func _focos(linea: String) -> Array:
	var r: Array = []
	for t in linea.strip_edges().split(" ", false).slice(2):
		var n: PackedStringArray = String(t).split(",")
		r.append(Vector3(n[0].to_float(), n[1].to_float(), n[2].to_float()))
	return r


func _generador() -> void:
	_ok("1 los mapas nuevos lo llevan encendido", float(Gen.extras_mapa_nuevo().get("hierba_focos", 0.0)) > 0.0)
	_ok("1 los parámetros por defecto (mapas ya hechos) no", not Gen.parametros_defecto().has("hierba_focos"))
	for sem in [7, 21, 108]:
		var con: Dictionary = _mapa(1.0, sem)
		var sin: Dictionary = _mapa(0.0, sem)
		var mucho: Dictionary = _mapa(3.0, sem)
		var lc: Array = _lineas(con, true)
		_ok("1 semilla %d: una línea de focos con el parámetro y ninguna sin él" % sem, lc.size() == 1 and _lineas(sin, true).is_empty())
		_ok("1 semilla %d: el resto del mapa es el mismo" % sem, con["filas"] == sin["filas"] and _lineas(con, false) == _lineas(sin, false))
		_ok("1 semilla %d: misma semilla, mismos focos" % sem, _lineas(_mapa(1.0, sem), true) == lc)
		if lc.is_empty():
			continue
		var fs: Array = _focos(String(lc[0]))
		_ok("1 semilla %d: hay focos, y más con más densidad" % sem, fs.size() > 0 and _focos(String(_lineas(mucho, true)[0])).size() > fs.size(), str(fs.size()))
		var mal: Array = fs.filter(func(f: Vector3) -> bool:
			var c := Vector2i(floori(f.x), floori(f.y))
			return _es_muro(con["filas"], c) or _es_muro(con["filas"], c + Vector2i(0, 1)))
		_ok("1 semilla %d: los focos caen en suelo y no pegados al borde sur" % sem, mal.is_empty(), str(mal))


func _es_muro(filas: PackedStringArray, c: Vector2i) -> bool:
	return c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= filas[c.y].length() or filas[c.y][c.x] == "#"


func _maqueta_con_focos() -> void:
	var linea: String = ""
	for l in FileAccess.get_file_as_string(RUTA_MAPA).split("\n"):
		if l.begins_with(MARCA):
			linea = l
	var fs: Array = _focos(linea)
	_ok("2 el mapa trae sus focos y la maqueta los lee", bool(maqueta.call("hierba_en_focos")) and (maqueta.get("_focos_hierba") as Array).size() == fs.size() and not fs.is_empty(), str(fs.size()))
	var s: float = Terreno3D.casilla
	var flojos: Array = fs.filter(func(f: Vector3) -> bool: return float(maqueta.call("_mata_hierba", f.x * s, f.y * s)) < 0.5)
	_ok("2 en el centro de cada foco hay hierba", flojos.is_empty(), str(flojos))
	var lado: int = int(maqueta.get("_lado"))
	var lejos: int = 0
	var fuera: int = 0
	var suelo: int = 0
	var con_hierba: int = 0
	for z in range(lado):
		for x in range(lado):
			var le: String = String(maqueta.call("_letra", Vector2i(x, z)))
			if le == "#" or le == "" or le == "v":
				continue
			suelo += 1
			var c := Vector2(x + 0.5, z + 0.5)
			var m: float = float(maqueta.call("_mata_hierba", c.x * s, c.y * s))
			con_hierba += 1 if m > 0.1 else 0
			if fs.all(func(f: Vector3) -> bool: return c.distance_to(Vector2(f.x, f.y)) > 2.5):
				lejos += 1
				fuera += 1 if m > 0.01 else 0
	_ok("2 lejos de los focos no hay hierba", lejos > 100 and fuera == 0, "%d de %d casillas" % [fuera, lejos])
	_ok("2 la hierba ocupa menos de un cuarto del suelo", con_hierba > 0 and float(con_hierba) / maxf(1.0, suelo) < 0.25, "%d de %d casillas" % [con_hierba, suelo])
