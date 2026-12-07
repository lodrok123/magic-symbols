extends SceneTree
## Crea (o regenera) el nivel de playtest PtCombate3 desde su entrada del lote herramientas/generador_mapas/lotes/playtest_puzles.json (5/12/2026). Es el mismo flujo que `crear_ptcombate2.gd`.
##   godot --headless --path . --script res://herramientas/crear_ptcombate3.gd                  regenera con la colocación guardada en el lote (no cambia nada si ya está)
##   godot --headless --path . --script res://herramientas/crear_ptcombate3.gd -- --buscar      busca semilla y salas para que las cinco plantillas queden en orden a → e por DISTANCIA
##                                                                                              AL INICIO DE VERDAD (hasta la zona del vigía). Guarda semilla y salas en el lote.
## Escribe mundo/datos_nivel/mapas/PtCombate3.txt y escenas/PruebaPtCombate3.tscn. Solo genera texto: no carga escenas.

const Lotes = preload("res://herramientas/generador_mapas/lotes.gd")
const Generador = preload("res://herramientas/generador_mapas/generador_mazmorra.gd")
const NIVEL: String = "PtCombate3"
const SEMILLAS_MAX: int = 150


func _initialize() -> void:
	var args: PackedStringArray = OS.get_cmdline_user_args()
	if args.has("--buscar") and not _buscar():
		print("FALLOS: 1")
		quit(1)
		return
	var r: Dictionary = Lotes.exportar_lote("playtest_puzles", {"solo": NIVEL, "escribir": not args.has("--solo-comprobar")})
	for inf in r["niveles"]:
		print("%s: %s %s" % [String(inf["nombre"]), String(inf["estado"]), String(inf["error"])])
		for l in inf["resumen"]:
			print("  · ", l)
		for a in inf["avisos"]:
			print("  aviso: ", a)
	for e in r["errores"]:
		print("ERROR: ", e)
	print("Escritos: ", r["escritos"])
	print("FALLOS: %d" % (r["errores"] as Array).size())
	quit(0 if bool(r["ok"]) else 1)


## Las salas de `asign` por distancia ANDANDO al inicio (sobre el plano final), de la más cercana a la más lejana. [] si algo no se estampó o dos salas empatan.
func _orden_final(m: Dictionary, asign: Dictionary) -> Array:
	for k in asign:
		if String((m["puzles"] as Dictionary).get(k, "")) != String(asign[k]):
			return []
	var filas: Array = m["filas"]
	var h: int = filas.size()
	var w: int = String(filas[0]).length()
	var ini: Vector2i = Vector2i(-1, -1)
	for y in range(h):
		var x: int = String(filas[y]).find("S")
		if x >= 0:
			ini = Vector2i(x, y)
	if ini.x < 0:
		return []
	var paso: Dictionary = {ini: 0}
	var cola: Array = [ini]
	var i0: int = 0
	while i0 < cola.size():
		var c: Vector2i = cola[i0]
		i0 += 1
		for d in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + d
			if n.x < 0 or n.y < 0 or n.x >= w or n.y >= h or paso.has(n):
				continue
			var ch: String = String(filas[n.y])[n.x]
			if ch == "#" or ch == " " or ch == "~":
				continue
			paso[n] = int(paso[c]) + 1
			cola.append(n)
	var zonas: Array = []
	var re_de: RegEx = RegEx.new()
	re_de.compile("pieza\\s+\\S+\\s+vigia\\s+\\d+\\s+\\d+\\s+de=(\\d+),(\\d+)\\.\\.(\\d+),(\\d+)")
	for l in m.get("lineas", []):
		var mm: RegExMatch = re_de.search(String(l))
		if mm != null:
			zonas.append(Rect2i(int(mm.get_string(1)), int(mm.get_string(2)), int(mm.get_string(3)) - int(mm.get_string(1)) + 1, int(mm.get_string(4)) - int(mm.get_string(2)) + 1))
	var dist: Dictionary = {}
	for s in m["salas"]:
		var r: Rect2i = s["rect"]
		for z in zonas:
			if r.has_point((z as Rect2i).position):
				r = z
				break
		var mejor: int = 99999
		for y in range(r.position.y, r.end.y):
			for x in range(r.position.x, r.end.x):
				mejor = mini(mejor, int(paso.get(Vector2i(x, y), 99999)))
		dist[int(s["id"])] = mejor
	var salas: Array = asign.keys()
	salas.sort_custom(func(a: Variant, b: Variant) -> bool: return int(dist[int(a)]) < int(dist[int(b)]))
	for i in range(salas.size() - 1):
		if int(dist[int(salas[i])]) == int(dist[int(salas[i + 1])]):
			return []
	return salas


func _buscar() -> bool:
	var lote: Dictionary = Lotes.leer_lote("playtest_puzles")
	var entrada: Dictionary = {}
	for e in lote["niveles"]:
		if String(e["nombre"]) == NIVEL:
			entrada = e
	var lista: Array = entrada["colocar"]["puzles"]
	for sem in range(1, SEMILLAS_MAX + 1):
		var par: Dictionary = Lotes.parametros_lote(entrada, lote)
		par["semilla"] = sem
		var r: Array = Generador.colocar_en_orden(par, lista)
		if r.is_empty():
			continue
		var asign: Dictionary = r[0]
		for vuelta in range(6):
			var m: Dictionary = Generador.new().generar(par, {}, {}, asign)
			if not (m["errores"] as Array).is_empty():
				break
			var orden: Array = _orden_final(m, asign)
			if orden.is_empty():
				break
			var bien: bool = true
			for i in range(lista.size()):
				bien = bien and String(asign[orden[i]]) == String(lista[i])
			if bien:
				print("semilla %d: orden a→e correcto (vuelta %d), salas %s" % [sem, vuelta, str(orden)])
				var nuevo: Dictionary = {}
				for i in range(lista.size()):
					nuevo[int(orden[i])] = lista[i]
				var c: Dictionary = Lotes.colocado_a_json({"puzles_mano": nuevo, "anadidos": [], "apariciones": []})
				for k in c:
					entrada[k] = c[k]
				(entrada["parametros"] as Dictionary)["semilla"] = float(sem)
				var err: String = Lotes.escribir_lote("playtest_puzles", lote)
				if err != "":
					print("ERROR al guardar el lote: ", err)
					return false
				return true
			var otro: Dictionary = {}
			for i in range(lista.size()):
				otro[int(orden[i])] = lista[i]
			asign = otro
	print("ERROR: ninguna semilla de 1 a %d deja las cinco plantillas en orden" % SEMILLAS_MAX)
	return false
