extends "res://herramientas/prueba_nivel_ruta.gd"
## 1/1/2027 (Pablo: «en ambos bosques, distribuir la hierba por secciones», «un camino de tierra con un guiado sutil» en el 02 y «objetos recolectables … que el jugador tenga que buscarlos»).
## Bosque 01 (Bosque01Prototipo01) y Bosque 02 (BosqueProto02), con sus escenas de verdad y sin ventana:
##   1 · HIERBA: cada bosque tiene focos; ocupan entre el 10 % y el 30 % del suelo `.`, parecido en los dos; cada mancha de `v` y `,` se ve; lejos de los focos no hay matas.
##   2 · CAMINO (Bosque 02): tierra seguida (`g`, y las piedras `R` del vado) de la entrada a la mano roja y de ahí a la muralla.
##   3 · RECOLECTABLES: una zona por claro con al menos el doble de sitios que su máximo; sitios en suelo, fuera de la tierra, de las piezas y de las entradas, y que se
##       alcanzan andando con las colisiones de verdad (puzles resueltos); lo repartido está entre el mínimo y el máximo; otra semilla, otro reparto.
##   4 · OTROS NIVELES: solo estas dos escenas usan la hierba en focos, solo estos dos mapas llevan focos y un nivel sin ellos siembra como siempre.
##   godot --headless --fixed-fps 30 --path . --script res://herramientas/prueba_bosques_secciones.gd
## Acaba con «FALLOS: n».

const RecAzar = preload("res://mundo/recolectables_azar.gd")
const Flora = preload("res://presentacion/acabado_bosque/pintado/flora.gd")
const BOSQUES: Array = ["Bosque01Prototipo01", "BosqueProto02"]
const ENTRADA_B2 := Vector2i(3, 28)
const MANO_ROJA := Vector2i(71, 12)
const MURALLA := Vector2i(82, 5)
const GUION_FOCOS: String = "res://presentacion/acabado_bosque/bosque01_hierba.gd"

var _cobertura: Dictionary = {}


class SinFocos extends Node:
	func focos() -> Array:
		return []
	func foco_en(_c: Vector2) -> float:
		return 0.0


func _escenario() -> void:
	_otros_niveles()
	for nivel: String in BOSQUES:
		await _bosque(nivel)
	if _cobertura.size() == 2:
		var a: float = _cobertura[BOSQUES[0]]
		var b: float = _cobertura[BOSQUES[1]]
		_ok("1 los dos bosques llevan una densidad parecida", absf(a - b) <= 0.06, "%.1f %% y %.1f %%" % [a * 100.0, b * 100.0])
	Partida.carpeta = Partida.CARPETA_DEFECTO
	RecAzar.semilla_forzada = -1


func _otros_niveles() -> void:
	var escenas: Array = []
	for f in DirAccess.get_files_at("res://escenas"):
		if f.ends_with(".tscn") and FileAccess.get_file_as_string("res://escenas/" + f).contains(GUION_FOCOS):
			escenas.append(f)
	escenas.sort()
	_ok("4 solo las dos escenas de estos bosques usan la hierba en focos", escenas == ["PruebaBosque01Prototipo01.tscn", "PruebaBosqueProto02.tscn"], str(escenas))
	var mapas: Array = []
	var carpeta: String = Exportador.ruta_mapa(BOSQUES[0]).get_base_dir()
	for f in DirAccess.get_files_at(carpeta):
		if f.ends_with(".txt") and not f.begins_with("Rev") and FileAccess.get_file_as_string(carpeta + "/" + f).contains("\n; focos_hierba"):
			mapas.append(f.get_basename())
	mapas.sort()
	_ok("4 solo estos dos mapas llevan focos (los `Rev*` son de laboratorio y ya los tenían)", mapas == BOSQUES, str(mapas))
	var pintor: Node3D = Flora.new()
	var vacio := SinFocos.new()
	var brotan: int = 0
	for i in range(200):
		brotan += 1 if bool(pintor.call("brota", vacio, Vector3(i * 1.7, 0.0, i * 0.9))) else 0
	_ok("4 sin focos, el pintado brota como siempre", brotan == 200, "%d de 200" % brotan)
	pintor.free()
	vacio.free()


func _bosque(nivel: String) -> void:
	print("")
	print("##### %s" % nivel)
	Partida.carpeta = CARPETA_RUTA
	Flags.nuevo()
	Estado.nuevo()
	RecAzar.semilla_forzada = 1
	RecAzar.ultimo_reparto.clear()
	kit_de_pruebas = false
	var t0: int = Time.get_ticks_msec()
	await cargar(Niveles.escena_de(nivel), HorneadorNivel.existe_nivel(nivel))
	print("      cargado en %d ms" % (Time.get_ticks_msec() - t0))
	if maqueta == null or jugador == null:
		return
	await _preparar_nivel(nivel)
	_m = _mapa_a_mano(nivel)
	_hierba(nivel)
	if nivel == "BosqueProto02":
		_camino()
	await _recolectables(nivel)
	_borrar_carpeta()
	var vieja: Node = maqueta
	maqueta = null
	vieja.free()
	await avanzar(6)


func _letra_en(c: Vector2i) -> String:
	var filas: PackedStringArray = _m["filas"]
	if c.y < 0 or c.y >= filas.size() or c.x < 0 or c.x >= filas[c.y].length():
		return "#"
	return filas[c.y][c.x]


func _hierba(nivel: String) -> void:
	var tiene: bool = maqueta.has_method("foco_en") and not (maqueta.call("focos") as Array).is_empty()
	_ok("1 %s tiene focos de hierba" % nivel, tiene)
	if not tiene:
		return
	var filas: PackedStringArray = _m["filas"]
	var focos: Array = maqueta.call("focos")
	var s: float = Terreno3D.casilla
	var suelo: int = 0
	var con: int = 0
	var lejos: int = 0
	var mal: int = 0
	var vistos: Dictionary = {}
	var ciegas: Array = []
	var manchas: int = 0
	var t0: int = Time.get_ticks_usec()
	for y in range(filas.size()):
		for x in range(filas[y].length()):
			var c := Vector2i(x, y)
			var l: String = filas[y][x]
			if l == ".":
				suelo += 1
				var p := Vector2(c) + Vector2(0.5, 0.5)
				con += 1 if float(maqueta.call("foco_en", p)) > 0.1 else 0
				if focos.all(func(f: Vector3) -> bool: return p.distance_to(Vector2(f.x, f.y)) > f.z * 1.9):
					lejos += 1
					mal += 1 if float(maqueta.call("_mata_hierba", p.x * s, p.y * s)) > 0.01 else 0
			elif (l == "v" or l == ",") and not vistos.has(c):
				manchas += 1
				var grupo: Array = [c]
				vistos[c] = true
				var i: int = 0
				var se_ve: bool = false
				while i < grupo.size():
					var q: Vector2i = grupo[i]
					i += 1
					se_ve = se_ve or float(maqueta.call("foco_en", Vector2(q) + Vector2(0.5, 0.5))) > 0.1
					for dy in [-1, 0, 1]:
						for dx in [-1, 0, 1]:
							var v: Vector2i = q + Vector2i(dx, dy)
							if not vistos.has(v) and _letra_en(v) == l:
								vistos[v] = true
								grupo.append(v)
				if not se_ve:
					ciegas.append("%s %s (%d)" % [l, str(c), grupo.size()])
	var cob: float = float(con) / maxf(1.0, suelo)
	_cobertura[nivel] = cob
	print("      %d focos · hierba en %d de %d casillas «.» (%.1f %%) · %d manchas de v y , · medido en %d ms" % [focos.size(), con, suelo, cob * 100.0, manchas, (Time.get_ticks_usec() - t0) / 1000])
	_ok("1 %s: la hierba va por secciones (10-30 %% del suelo)" % nivel, cob >= 0.10 and cob <= 0.30, "%.1f %%" % (cob * 100.0))
	_ok("1 %s: lejos de los focos el suelo queda limpio" % nivel, lejos > 100 and mal == 0, "%d de %d casillas" % [mal, lejos])
	_ok("1 %s: cada mancha de v y , lleva su foco" % nivel, ciegas.is_empty(), str(ciegas.slice(0, 12)))


func _tierra(desde: Vector2i, hasta: Vector2i) -> bool:
	var vistos: Dictionary = {desde: true}
	var cola: Array = [desde]
	var i: int = 0
	while i < cola.size():
		var c: Vector2i = cola[i]
		i += 1
		if c == hasta:
			return true
		for d in [Vector2i(0, -1), Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0)]:
			var v: Vector2i = c + d
			if not vistos.has(v) and (_letra_en(v) == "g" or _letra_en(v) == "R"):
				vistos[v] = true
				cola.append(v)
	return false


func _camino() -> void:
	_ok("2 hay tierra seguida de la entrada a la mano roja", _tierra(ENTRADA_B2, MANO_ROJA))
	_ok("2 y de la mano roja a la muralla", _tierra(MANO_ROJA, MURALLA))


func _recolectables(nivel: String) -> void:
	var zonas: Array = []
	var piezas: Dictionary = {}
	var entradas: Array = []
	for l in _m["lineas"]:
		var t: PackedStringArray = String(l).substr(1).strip_edges().split(" ", false)
		if t.size() < 5 or t[0] != "pieza":
			continue
		var c := Vector2i(t[3].to_int(), t[4].to_int())
		if t[2] == "zona_recolectables":
			var z: Dictionary = {"id": t[1], "min": 0, "max": 0, "sitios": []}
			for k in range(5, t.size()):
				var par: PackedStringArray = t[k].split("=")
				if par[0] == "min" or par[0] == "max":
					z[par[0]] = par[1].to_int()
				elif par[0] == "sitios":
					z["sitios"] = Puzle3D._lista_celdas(par[1])[1]
			zonas.append(z)
		else:
			piezas[c] = t[1]
			if t[2] == "entrada":
				entradas.append(c)
	var todos: Array = []
	var flojas: Array = []
	var mal_puestos: Array = []
	var minimo: int = 0
	var maximo: int = 0
	for z: Dictionary in zonas:
		minimo += int(z["min"])
		maximo += int(z["max"])
		if (z["sitios"] as Array).size() < 2 * int(z["max"]) or int(z["min"]) < 1:
			flojas.append(z["id"])
		for s: Vector2i in z["sitios"]:
			if todos.has(s) or piezas.has(s) or not [".", ","].has(_letra_en(s)) or entradas.any(func(e: Vector2i) -> bool: return maxi(absi(e.x - s.x), absi(e.y - s.y)) < 4):
				mal_puestos.append("%s %s" % [z["id"], str(s)])
			todos.append(s)
	print("      %d zonas · %d sitios · salen entre %d y %d" % [zonas.size(), todos.size(), minimo, maximo])
	_ok("3 %s: hay zonas de recolectables en los claros" % nivel, zonas.size() >= 12, str(zonas.size()))
	_ok("3 %s: cada zona tiene al menos el doble de sitios que su máximo" % nivel, flojas.is_empty(), str(flojas))
	_ok("3 %s: sitios en suelo, sin repetir, fuera de la tierra, de las piezas y de las entradas" % nivel, mal_puestos.is_empty(), str(mal_puestos.slice(0, 12)))
	var salidos: int = RecAzar.ultimo_reparto.size()
	_ok("3 %s: al cargar sale entre el mínimo y el máximo" % nivel, salidos >= minimo and salidos <= maximo, "%d (de %d a %d)" % [salidos, minimo, maximo])
	var repartos: Array = []
	for semilla: int in [1, 2, 1]:
		RecAzar.semilla_forzada = semilla
		var r: Array = []
		for z: Dictionary in zonas:
			r.append_array(RecAzar.sortear(z["sitios"], "bosque", int(z["min"]), int(z["max"]), RecAzar.nuevo_dado(String(z["id"]))))
		repartos.append(str(r))
	_ok("3 %s: otra semilla, otro reparto; la misma, el mismo" % nivel, repartos[0] != repartos[1] and repartos[0] == repartos[2])
	for y in range(int(_m["alto"])):
		for x in range(int(_m["ancho"])):
			Terreno3D.es_parcial(Vector2i(x, y), true)
	await avanzar(FOTOGRAMAS_FORMAS)
	var pisadas: Dictionary = _andar_fino(_casillas_que_abre_un_puzle())
	var sin_llegar: Array = todos.filter(func(s: Vector2i) -> bool: return not (pisadas.has(s) or _junto(pisadas, s)))
	_ok("3 %s: todos los sitios se alcanzan andando" % nivel, sin_llegar.is_empty(), "%d de %d: %s" % [sin_llegar.size(), todos.size(), str(sin_llegar.slice(0, 16))])
