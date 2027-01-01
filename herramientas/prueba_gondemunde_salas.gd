extends "res://herramientas/comprobar_puzles_agua.gd"
## 22/12/2026 · LAS SALAS DE LOS SUBNIVELES DE GONDEMUNDE, EN SU SITIO. Ejecuta las líneas `; prueba` de cada sala (herramientas/montar_gondemunde.py → docs/conceptos/gondemunde_subniveles/salas.json)
## dentro del nivel definitivo (GondCasas, GondPrision, GondTorre), no en un mapa generado: mismas paredes, mismas piezas vecinas, misma luz.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_gondemunde_salas.gd                      (todas)
##   … -- gs_horno gs_bodega          (solo esas salas)        … -- gs_horno/A        (solo las pruebas cuyo nombre contiene «A»)

const SALAS_JSON: String = "res://docs/conceptos/gondemunde_subniveles/salas.json"

var _sala: Dictionary = {}


func _escenario() -> void:
	_muro_defecto = Hechizo.MURO_POR_GEOMETRIA
	var solo: PackedStringArray = OS.get_cmdline_user_args()
	var json: String = SALAS_JSON
	for i in range(solo.size() - 1, -1, -1):
		if solo[i].begins_with("json="):                     # 25/12/2026: otra tanda de salas (p. ej. json=res://docs/conceptos/gondemunde_cerrojos/salas.json)
			json = solo[i].trim_prefix("json=")
			solo.remove_at(i)
	var salas: Array = JSON.parse_string(FileAccess.get_file_as_string(json))
	for s in salas:
		_sala = s
		var filtro: String = ""
		var va: bool = solo.is_empty()
		for a in solo:
			if a.get_slice("/", 0) == String(s["cid"]):
				va = true
				filtro = a.get_slice("/", 1) if a.contains("/") else ""
		if not va:
			continue
		for texto in (s["pruebas"] as Array):
			if filtro != "" and not String(texto).get_slice(":", 0).contains(filtro):
				continue
			_n += 1
			_resultados.append(await _una(String(s["cid"]), {"mapa": {}}, 0, String(texto), "P%d" % _n))
	_ok("se ha probado alguna sala", _n > 0)
	_tabla()


## En vez de generar un mapa: carga el nivel de la sala y dice dónde cae.
func _caso(_cid: String, etiqueta: String, _ancla: String, _dx: int, _dy: int, _ancho: int = 0, _extra: Dictionary = {}, _semilla0: int = 1) -> bool:
	Flags.nuevo()
	Estado.nuevo()
	_error_caso = ""
	_o = Vector2i(int(_sala["x"]), int(_sala["y"]))
	_tw = int(_sala["w"])
	_th = int(_sala["h"])
	_m = {"salas": [], "lineas": _lineas_de(String(_sala["nivel"]), String(_sala["pref"]))}
	if maqueta != null:
		maqueta.queue_free()
		maqueta = null
		await avanzar(8)
	await cargar("res://escenas/Prueba%s.tscn" % String(_sala["nivel"]), false)
	if maqueta == null:
		_error_caso = "no carga la escena"
		return false
	await avanzar(20)
	_z = maqueta.get_node_or_null("Puzles") as Puzle3D
	_ok("%s: el nivel monta sus piezas sin avisos" % etiqueta, _z != null and _z.avisos.is_empty(), str(_z.avisos) if _z != null else "sin Puzle3D")
	if _z == null:
		_error_caso = "el nivel no trae Puzle3D"
	elif not _z.avisos.is_empty():
		_error_caso = "el Puzle3D avisa: " + str(_z.avisos)
	lanzador.tinta = null
	return _z != null


func _lineas_de(nivel: String, pref: String) -> Array:
	var r: Array = []
	for l in FileAccess.get_file_as_string("res://mundo/datos_nivel/mapas/%s.txt" % nivel).split("\n"):
		if l.begins_with("; pieza " + pref):
			r.append(l)
	return r
